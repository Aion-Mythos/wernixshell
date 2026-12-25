//! Frecency: how often and how recently the user opened something.
//!
//! Each path stores `(score, last_opened)`. The effective value decays with a
//! 14-day half-life; opening adds 1 after decaying the stored score. The table is a
//! small binary file (`$XDG_STATE_HOME/wernixd/frecency.db`), capped at 5000 paths.

use crate::index::fnv64;
use std::collections::HashMap;
use std::io::{self, Write};
use std::path::Path;

pub const HALF_LIFE_SECS: f32 = 14.0 * 86400.0;
pub const MAX_ENTRIES: usize = 5000;
const MAGIC: &[u8; 4] = b"WXQF";
const VERSION: u32 = 1;

#[derive(Default)]
pub struct Frecency {
    map: HashMap<String, (f32, i64)>,
    pub dirty: bool,
}

fn decay(age_secs: i64) -> f32 {
    0.5f32.powf(age_secs.max(0) as f32 / HALF_LIFE_SECS)
}

/// Ranking bonus (added to the match score) for a frecency value.
pub fn bonus(value: f32) -> f32 {
    (18.0 * (1.0 + value).ln()).min(60.0)
}

impl Frecency {
    pub fn len(&self) -> usize {
        self.map.len()
    }
    pub fn is_empty(&self) -> bool {
        self.map.is_empty()
    }

    pub fn bump(&mut self, path: &str, now: i64) -> f32 {
        let e = self.map.entry(path.to_string()).or_insert((0.0, now));
        e.0 = e.0 * decay(now - e.1) + 1.0;
        e.1 = now;
        self.dirty = true;
        let v = e.0;
        if self.map.len() > MAX_ENTRIES + MAX_ENTRIES / 4 {
            self.prune(now);
        }
        v
    }

    pub fn value(&self, path: &str, now: i64) -> f32 {
        self.map
            .get(path)
            .map(|(s, t)| s * decay(now - t))
            .unwrap_or(0.0)
    }

    /// All entries with their current value, best first.
    pub fn ranked(&self, now: i64) -> Vec<(&str, f32)> {
        let mut v: Vec<(&str, f32)> = self
            .map
            .iter()
            .map(|(p, (s, t))| (p.as_str(), s * decay(now - t)))
            .collect();
        v.sort_by(|a, b| b.1.total_cmp(&a.1).then_with(|| a.0.cmp(b.0)));
        v
    }

    pub fn prune(&mut self, now: i64) {
        let keep: std::collections::HashSet<String> = self
            .ranked(now)
            .into_iter()
            .take(MAX_ENTRIES)
            .filter(|(_, v)| *v > 0.02)
            .map(|(p, _)| p.to_string())
            .collect();
        if keep.len() != self.map.len() {
            self.map.retain(|p, _| keep.contains(p));
            self.dirty = true;
        }
    }

    pub fn save(&mut self, path: &Path, now: i64) -> io::Result<()> {
        self.prune(now);
        crate::paths::atomic_write(path, |w| {
            let mut buf: Vec<u8> = Vec::new();
            buf.extend_from_slice(MAGIC);
            buf.extend_from_slice(&VERSION.to_le_bytes());
            buf.extend_from_slice(&(self.map.len() as u32).to_le_bytes());
            for (p, (s, t)) in &self.map {
                buf.extend_from_slice(&(p.len() as u16).to_le_bytes());
                buf.extend_from_slice(p.as_bytes());
                buf.extend_from_slice(&s.to_le_bytes());
                buf.extend_from_slice(&t.to_le_bytes());
            }
            let sum = fnv64(&buf);
            buf.extend_from_slice(&sum.to_le_bytes());
            w.write_all(&buf)
        })?;
        self.dirty = false;
        Ok(())
    }

    pub fn load(path: &Path) -> Result<Frecency, String> {
        let d = std::fs::read(path).map_err(|e| e.to_string())?;
        if d.len() < 20 {
            return Err("too short".into());
        }
        let (body, tail) = d.split_at(d.len() - 8);
        if fnv64(body) != u64::from_le_bytes(tail.try_into().unwrap()) {
            return Err("checksum mismatch".into());
        }
        if &body[..4] != MAGIC || u32::from_le_bytes(body[4..8].try_into().unwrap()) != VERSION {
            return Err("bad header".into());
        }
        let n = u32::from_le_bytes(body[8..12].try_into().unwrap()) as usize;
        let mut p = 12;
        let mut map = HashMap::new();
        for _ in 0..n {
            let l =
                u16::from_le_bytes(body.get(p..p + 2).ok_or("trunc")?.try_into().unwrap()) as usize;
            p += 2;
            let s = std::str::from_utf8(body.get(p..p + l).ok_or("trunc")?)
                .map_err(|e| e.to_string())?;
            p += l;
            let sc = f32::from_le_bytes(body.get(p..p + 4).ok_or("trunc")?.try_into().unwrap());
            let t = i64::from_le_bytes(body.get(p + 4..p + 12).ok_or("trunc")?.try_into().unwrap());
            p += 12;
            map.insert(s.to_string(), (sc, t));
        }
        Ok(Frecency { map, dirty: false })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bump_decay_and_rank() {
        let mut f = Frecency::default();
        let day = 86400;
        f.bump("/a", 0);
        f.bump("/a", 0);
        f.bump("/b", 0);
        assert!(f.value("/a", 0) > f.value("/b", 0));
        // after one half-life the value halves
        let v = f.value("/a", 14 * day);
        assert!((v - 1.0).abs() < 0.01, "{v}");
        // a fresh open of /b beats an old /a
        f.bump("/b", 60 * day);
        assert_eq!(f.ranked(60 * day)[0].0, "/b");
        assert!(bonus(0.0) == 0.0 && bonus(100.0) <= 60.0 && bonus(5.0) > bonus(1.0));
    }

    #[test]
    fn save_load_and_prune() {
        let dir = std::env::temp_dir().join(format!("wxq-fr-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let file = dir.join("frecency.db");
        let mut f = Frecency::default();
        f.bump("/home/u/x", 100);
        f.save(&file, 100).unwrap();
        let g = Frecency::load(&file).unwrap();
        assert_eq!(g.len(), 1);
        assert!((g.value("/home/u/x", 100) - 1.0).abs() < 1e-6);
        // ancient entries are pruned
        let mut h = Frecency::default();
        h.bump("/old", 0);
        h.prune(10 * 365 * 86400);
        assert!(h.is_empty());
        let _ = std::fs::remove_dir_all(&dir);
    }
}
