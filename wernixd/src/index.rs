//! The in-memory index: a struct-of-arrays over one path arena.
//!
//! Layout (per entry id): `off`/`len` locate the full path in `arena`,
//! `name_off` is where the basename starts inside that path, and `sig` holds
//! bit-sliced signatures of the basenames that the search code ANDs together.
//! Removal marks an entry dead (tombstone); `compact()` squeezes the
//! tombstones out once there are enough of them. Ids are therefore stable except
//! across a compaction.

use std::collections::HashMap;
use std::hash::{BuildHasherDefault, Hasher};
use std::io::{self, Write};
use std::path::Path;

pub const NONE: u32 = u32::MAX;
pub const F_DIR: u8 = 1;
pub const F_HIDDEN: u8 = 2;
pub const F_DEAD: u8 = 4;

const MAGIC: &[u8; 4] = b"WXQI";
pub const FORMAT_VERSION: u32 = 1;

/// Metadata supplied by the scanner / watcher.
#[derive(Clone, Copy, Debug)]
pub struct Meta {
    pub dir: bool,
    pub mtime: i64,
    pub size: u64,
}

/// Hasher for keys that are already well-mixed (u64 path hashes, u32 ids).
#[derive(Default)]
pub struct IdHasher(u64);
impl Hasher for IdHasher {
    fn finish(&self) -> u64 {
        self.0
    }
    fn write(&mut self, bytes: &[u8]) {
        for b in bytes {
            self.0 = (self.0 ^ *b as u64).wrapping_mul(0x100000001b3);
        }
    }
    fn write_u64(&mut self, i: u64) {
        self.0 = i;
    }
    fn write_u32(&mut self, i: u32) {
        self.0 = (i as u64).wrapping_mul(0x9E3779B97F4A7C15);
    }
}
pub type IdMap<K, V> = HashMap<K, V, BuildHasherDefault<IdHasher>>;

pub fn fnv64(bytes: &[u8]) -> u64 {
    let mut h: u64 = 0xcbf29ce484222325;
    for b in bytes {
        h = (h ^ *b as u64).wrapping_mul(0x100000001b3);
    }
    h
}

/// Character-presence signature of an (already considered) name.
/// Bits 0-25 a-z, 26-35 0-9, 36 '.', 37 '-', 38 '_', 39 ' '. Non-ASCII sets no bit,
/// so Unicode case differences can never cause a false negative.
#[inline]
pub fn char_mask(s: &[u8]) -> u64 {
    let mut m = 0u64;
    for &b in s {
        m |= match b {
            b'a'..=b'z' => 1u64 << (b - b'a'),
            b'A'..=b'Z' => 1u64 << (b - b'A'),
            b'0'..=b'9' => 1u64 << (26 + (b - b'0')),
            b'.' => 1 << 36,
            b'-' => 1 << 37,
            b'_' => 1 << 38,
            b' ' => 1 << 39,
            _ => 0,
        };
    }
    m
}

/// Bit-sliced per-entry signatures (one bitmap per signature bit, indexed by entry id).
/// A query ANDs a handful of bitmaps to obtain its candidate set without touching entries.
pub struct Sig {
    /// slice c: basename contains character class c (see `char_mask`)
    pub(crate) letters: Vec<Vec<u64>>,
    /// slice c: some word in the basename starts with character class c
    pub(crate) inits: Vec<Vec<u64>>,
    /// slice k: bloom filter of adjacent ASCII byte pairs of the basename
    pub(crate) bloom: Vec<Vec<u64>>,
    pub(crate) alive: Vec<u64>,
    pub(crate) dirs: Vec<u64>,
}

pub const BLOOM_BITS: usize = 128;

#[inline]
pub fn bloom_slot(a: u8, b: u8) -> usize {
    let (a, b) = (a.to_ascii_lowercase() as u32, b.to_ascii_lowercase() as u32);
    ((a * 257 + b).wrapping_mul(0x9E37_79B1) >> 25) as usize
}

/// Is position `p` the start of a "word" (start, after a non-alphanumeric, or a camelCase hump)?
#[inline]
pub fn is_word_start(name: &[u8], p: usize) -> bool {
    if p == 0 {
        return true;
    }
    let (prev, cur) = (name[p - 1], name[p]);
    !prev.is_ascii_alphanumeric() || (prev.is_ascii_lowercase() && cur.is_ascii_uppercase())
}

impl Sig {
    fn new() -> Sig {
        Sig {
            letters: vec![Vec::new(); 40],
            inits: vec![Vec::new(); 40],
            bloom: vec![Vec::new(); BLOOM_BITS],
            alive: Vec::new(),
            dirs: Vec::new(),
        }
    }

    fn bytes(&self) -> usize {
        let v = |x: &Vec<Vec<u64>>| x.iter().map(|b| b.capacity() * 8).sum::<usize>();
        v(&self.letters)
            + v(&self.inits)
            + v(&self.bloom)
            + (self.alive.capacity() + self.dirs.capacity()) * 8
    }

    fn add(&mut self, id: u32, name: &[u8], dir: bool) {
        let w = (id >> 6) as usize;
        if self.alive.len() <= w {
            for v in self
                .letters
                .iter_mut()
                .chain(self.inits.iter_mut())
                .chain(self.bloom.iter_mut())
            {
                v.resize(w + 1, 0);
            }
            self.alive.resize(w + 1, 0);
            self.dirs.resize(w + 1, 0);
        }
        let bit = 1u64 << (id & 63);
        self.alive[w] |= bit;
        if dir {
            self.dirs[w] |= bit;
        }
        let mut m = char_mask(name);
        while m != 0 {
            let c = m.trailing_zeros() as usize;
            self.letters[c][w] |= bit;
            m &= m - 1;
        }
        let mut m = 0u64;
        for p in 0..name.len() {
            if is_word_start(name, p) {
                m |= char_mask(&name[p..p + 1]);
            }
        }
        while m != 0 {
            let c = m.trailing_zeros() as usize;
            self.inits[c][w] |= bit;
            m &= m - 1;
        }
        let mut b = 0u128;
        for pair in name.windows(2) {
            if pair[0].is_ascii() && pair[1].is_ascii() {
                b |= 1u128 << bloom_slot(pair[0], pair[1]);
            }
        }
        while b != 0 {
            let k = b.trailing_zeros() as usize;
            self.bloom[k][w] |= bit;
            b &= b - 1;
        }
    }

    fn kill(&mut self, id: u32) {
        self.alive[(id >> 6) as usize] &= !(1u64 << (id & 63));
    }
}

pub struct Index {
    pub(crate) arena: Vec<u8>,
    pub(crate) off: Vec<u32>,
    pub(crate) len: Vec<u16>,
    pub(crate) name_off: Vec<u16>,
    pub(crate) flags: Vec<u8>,
    pub(crate) depth: Vec<u8>,
    pub(crate) parent: Vec<u32>,
    pub(crate) mtime: Vec<u32>,
    pub(crate) size: Vec<u64>,
    pub(crate) sig: Sig,
    /// Exclusive end of the subtree of each entry (valid for ids < `ordered_len`).
    pub(crate) sub_end: Vec<u32>,
    /// Entries below this id are in depth-first preorder (subtrees are contiguous).
    pub(crate) ordered_len: usize,
    map: IdMap<u64, u32>,
    pub(crate) dirs: Vec<u32>,
    files: usize,
    ndirs: usize,
    dead: usize,
    roots: Vec<String>,
    pub last_scan: i64,
    /// Frecency bonus per entry id (kept small: only entries that were ever opened).
    pub(crate) boost: IdMap<u32, f32>,
}

impl Index {
    pub fn new(roots: Vec<String>) -> Index {
        Index {
            arena: Vec::new(),
            off: vec![],
            len: vec![],
            name_off: vec![],
            flags: vec![],
            depth: vec![],
            parent: vec![],
            mtime: vec![],
            size: vec![],
            sig: Sig::new(),
            sub_end: vec![],
            ordered_len: 0,
            map: IdMap::default(),
            dirs: vec![],
            files: 0,
            ndirs: 0,
            dead: 0,
            roots,
            last_scan: 0,
            boost: IdMap::default(),
        }
    }

    pub fn with_capacity(roots: Vec<String>, n: usize) -> Index {
        let mut i = Index::new(roots);
        i.arena.reserve(n * 56);
        i.off.reserve(n);
        i.len.reserve(n);
        i.name_off.reserve(n);
        i.flags.reserve(n);
        i.depth.reserve(n);
        i.parent.reserve(n);
        i.mtime.reserve(n);
        i.size.reserve(n);
        i.sub_end.reserve(n);
        i.map.reserve(n);
        i
    }

    pub fn roots(&self) -> &[String] {
        &self.roots
    }
    /// Number of id slots, including tombstones.
    pub fn slots(&self) -> usize {
        self.off.len()
    }
    pub fn files(&self) -> usize {
        self.files
    }
    pub fn dirs_count(&self) -> usize {
        self.ndirs
    }
    pub fn live(&self) -> usize {
        self.files + self.ndirs
    }

    #[inline]
    pub fn path(&self, id: u32) -> &str {
        let i = id as usize;
        let s = self.off[i] as usize;
        let e = s + self.len[i] as usize;
        // SAFETY: every byte range in `arena` was copied from a `&str` (insert) or
        // validated with `from_utf8` (load), and ranges never straddle entries.
        unsafe { std::str::from_utf8_unchecked(&self.arena[s..e]) }
    }

    #[inline]
    pub fn name(&self, id: u32) -> &str {
        let i = id as usize;
        let s = self.off[i] as usize + self.name_off[i] as usize;
        let e = self.off[i] as usize + self.len[i] as usize;
        // SAFETY: name_off is always at a char boundary ('/' + 1 or 0).
        unsafe { std::str::from_utf8_unchecked(&self.arena[s..e]) }
    }

    #[inline]
    pub fn is_live(&self, id: u32) -> bool {
        (id as usize) < self.flags.len() && self.flags[id as usize] & F_DEAD == 0
    }
    /// (mtime, size, is_dir) of an entry.
    pub fn info(&self, id: u32) -> (i64, u64, bool) {
        let i = id as usize;
        (
            self.mtime[i] as i64,
            self.size[i],
            self.flags[i] & F_DIR != 0,
        )
    }

    pub fn is_dir(&self, id: u32) -> bool {
        self.flags[id as usize] & F_DIR != 0
    }

    pub fn lookup(&self, path: &str) -> Option<u32> {
        let id = *self.map.get(&fnv64(path.as_bytes()))?;
        (self.is_live(id) && self.path(id) == path).then_some(id)
    }

    /// Relative components of `path` under the matching root: (hidden, depth).
    fn classify(&self, path: &str) -> (bool, u8) {
        let rel = self
            .roots
            .iter()
            .find_map(|r| {
                path.strip_prefix(r.as_str())
                    .and_then(|x| x.strip_prefix('/'))
                    .or(if r == "/" {
                        path.strip_prefix('/')
                    } else {
                        None
                    })
            })
            .unwrap_or(path.trim_start_matches('/'));
        let mut hidden = false;
        let mut depth = 0u32;
        for c in rel.split('/').filter(|c| !c.is_empty()) {
            depth += 1;
            hidden |= c.starts_with('.');
        }
        (hidden, depth.min(255) as u8)
    }

    /// Insert or update. Returns false if the path was rejected (too long / arena full).
    pub fn upsert(&mut self, path: &str, meta: Meta) -> bool {
        if path.len() > u16::MAX as usize || self.arena.len() + path.len() >= u32::MAX as usize {
            return false;
        }
        if let Some(id) = self.lookup(path) {
            if self.is_dir(id) == meta.dir {
                self.mtime[id as usize] = meta.mtime.clamp(0, u32::MAX as i64) as u32;
                self.size[id as usize] = meta.size;
                return true;
            }
            self.remove(path);
        }
        let bytes = path.as_bytes();
        let slash = path.rfind('/').map(|i| i + 1).unwrap_or(0);
        let (hidden, depth) = self.classify(path);
        let id = self.off.len() as u32;
        let parent = if slash > 1 {
            self.map
                .get(&fnv64(&bytes[..slash - 1]))
                .copied()
                .filter(|p| self.is_live(*p) && self.is_dir(*p) && self.path(*p).len() == slash - 1)
                .unwrap_or(NONE)
        } else {
            NONE
        };
        self.off.push(self.arena.len() as u32);
        self.arena.extend_from_slice(bytes);
        self.len.push(path.len() as u16);
        self.name_off.push(slash as u16);
        let mut f = 0;
        if meta.dir {
            f |= F_DIR;
            self.dirs.push(id);
            self.ndirs += 1;
        } else {
            self.files += 1;
        }
        if hidden {
            f |= F_HIDDEN;
        }
        self.flags.push(f);
        self.depth.push(depth);
        self.parent.push(parent);
        self.mtime.push(meta.mtime.clamp(0, u32::MAX as i64) as u32);
        self.size.push(meta.size);
        self.sig.add(id, &bytes[slash..], meta.dir);
        self.sub_end.push(id + 1);
        self.map.insert(fnv64(bytes), id);
        true
    }

    fn kill(&mut self, id: u32) {
        let h = fnv64(self.path(id).as_bytes());
        if self.map.get(&h) == Some(&id) {
            self.map.remove(&h);
        }
        let f = &mut self.flags[id as usize];
        if *f & F_DIR != 0 {
            self.ndirs -= 1;
        } else {
            self.files -= 1;
        }
        *f |= F_DEAD;
        self.dead += 1;
        self.boost.remove(&id);
        self.sig.kill(id);
    }

    /// Remove a path and, if it is a directory, everything below it. Returns the count removed.
    pub fn remove(&mut self, path: &str) -> usize {
        let Some(id) = self.lookup(path) else {
            return 0;
        };
        let was_dir = self.is_dir(id);
        self.kill(id);
        let mut n = 1;
        if was_dir {
            let prefix = format!("{path}/");
            let pb = prefix.as_bytes();
            for i in 0..self.off.len() as u32 {
                if self.flags[i as usize] & F_DEAD == 0 {
                    let s = self.off[i as usize] as usize;
                    let l = self.len[i as usize] as usize;
                    if l > pb.len() && self.arena[s..s + pb.len()] == *pb {
                        self.kill(i);
                        n += 1;
                    }
                }
            }
        }
        n
    }

    /// Set the frecency bonus of an entry (0 removes it).
    pub fn set_boost(&mut self, id: u32, bonus: f32) {
        if bonus > 0.0 {
            self.boost.insert(id, bonus);
        } else {
            self.boost.remove(&id);
        }
    }

    pub fn clear_boosts(&mut self) {
        self.boost.clear();
    }

    pub fn needs_compaction(&self) -> bool {
        self.dead > 2000 && self.dead * 5 > self.off.len()
    }

    /// Drop tombstones. Invalidates entry ids (the boost map is remapped).
    pub fn compact(&mut self) {
        if self.dead == 0 {
            return;
        }
        let n = self.live();
        let mut remap = vec![NONE; self.off.len()];
        let mut fresh = Index::with_capacity(self.roots.clone(), n);
        fresh.last_scan = self.last_scan;
        for id in 0..self.off.len() as u32 {
            if self.flags[id as usize] & F_DEAD != 0 {
                continue;
            }
            remap[id as usize] = fresh.off.len() as u32;
            fresh.push_raw(self, id);
        }
        for p in fresh.parent.iter_mut() {
            if *p != NONE {
                *p = remap[*p as usize];
            }
        }
        let region = if self.ordered_len == 0 {
            0
        } else {
            (0..self.ordered_len)
                .filter(|i| self.flags[*i] & F_DEAD == 0)
                .count()
        };
        for (k, v) in &self.boost {
            let nk = remap[*k as usize];
            if nk != NONE {
                fresh.boost.insert(nk, *v);
            }
        }
        fresh.finalize_order(region);
        *self = fresh;
    }

    /// Copy entry `id` of `src` verbatim (parent left as the old id; caller remaps).
    fn push_raw(&mut self, src: &Index, id: u32) {
        let i = id as usize;
        let new_id = self.off.len() as u32;
        let path = src.path(id).as_bytes();
        self.off.push(self.arena.len() as u32);
        self.arena.extend_from_slice(path);
        self.len.push(src.len[i]);
        self.name_off.push(src.name_off[i]);
        self.flags.push(src.flags[i]);
        self.depth.push(src.depth[i]);
        self.parent.push(src.parent[i]);
        self.mtime.push(src.mtime[i]);
        self.size.push(src.size[i]);
        self.sig.add(
            new_id,
            &path[src.name_off[i] as usize..],
            src.flags[i] & F_DIR != 0,
        );
        self.sub_end.push(new_id + 1);
        self.map.insert(fnv64(path), new_id);
        if src.flags[i] & F_DIR != 0 {
            self.dirs.push(new_id);
            self.ndirs += 1;
        } else {
            self.files += 1;
        }
    }

    /// Approximate resident heap size in bytes.
    pub fn heap_bytes(&self) -> usize {
        self.arena.capacity()
            + self.off.capacity() * 4
            + self.len.capacity() * 2
            + self.name_off.capacity() * 2
            + self.flags.capacity()
            + self.depth.capacity()
            + self.parent.capacity() * 4
            + self.mtime.capacity() * 4
            + self.size.capacity() * 8
            + self.sig.bytes()
            + self.sub_end.capacity() * 4
            + self.map.capacity() * 13
            + self.dirs.capacity() * 4
    }

    // ---------- persistence ----------

    /// Serialise live entries (tombstones are skipped, ids renumbered).
    pub fn save(&self, path: &Path) -> io::Result<()> {
        let live = self.live();
        let mut remap = vec![NONE; self.off.len()];
        let mut next = 0u32;
        for (i, r) in remap.iter_mut().enumerate() {
            if self.flags[i] & F_DEAD == 0 {
                *r = next;
                next += 1;
            }
        }
        crate::paths::atomic_write(path, |w| {
            let mut hw = HashWriter::new(w);
            hw.write_all(MAGIC)?;
            hw.write_all(&FORMAT_VERSION.to_le_bytes())?;
            hw.write_all(&self.last_scan.to_le_bytes())?;
            hw.write_all(&(self.roots.len() as u32).to_le_bytes())?;
            for r in &self.roots {
                hw.write_all(&(r.len() as u32).to_le_bytes())?;
                hw.write_all(r.as_bytes())?;
            }
            hw.write_all(&(live as u64).to_le_bytes())?;
            let alive: Vec<usize> = (0..self.off.len())
                .filter(|i| self.flags[*i] & F_DEAD == 0)
                .collect();
            for &i in &alive {
                let p = self.path(i as u32).as_bytes();
                hw.write_all(&(p.len() as u16).to_le_bytes())?;
                hw.write_all(&[self.name_off[i] as u8, (self.name_off[i] >> 8) as u8])?;
                hw.write_all(&[self.flags[i], self.depth[i]])?;
                let par = if self.parent[i] == NONE {
                    NONE
                } else {
                    remap[self.parent[i] as usize]
                };
                hw.write_all(&par.to_le_bytes())?;
                hw.write_all(&self.mtime[i].to_le_bytes())?;
                hw.write_all(&self.size[i].to_le_bytes())?;
                hw.write_all(p)?;
            }
            let sum = hw.sum;
            hw.inner.write_all(&sum.to_le_bytes())
        })
    }

    /// Load a cache file. Any problem (corruption, version, different roots) yields `Err`.
    pub fn load(path: &Path, expect_roots: &[String]) -> Result<Index, String> {
        let data = std::fs::read(path).map_err(|e| e.to_string())?;
        if data.len() < 8 + 8 {
            return Err("too short".into());
        }
        let (body, tail) = data.split_at(data.len() - 8);
        if fnv64(body) != u64::from_le_bytes(tail.try_into().unwrap()) {
            return Err("checksum mismatch".into());
        }
        let mut c = Cursor { d: body, p: 0 };
        if c.take(4)? != MAGIC {
            return Err("bad magic".into());
        }
        let ver = c.u32()?;
        if ver != FORMAT_VERSION {
            return Err(format!("format version {ver} != {FORMAT_VERSION}"));
        }
        let last_scan = c.u64()? as i64;
        let nroots = c.u32()? as usize;
        let mut roots = Vec::new();
        for _ in 0..nroots {
            let l = c.u32()? as usize;
            roots.push(String::from_utf8(c.take(l)?.to_vec()).map_err(|e| e.to_string())?);
        }
        if roots != expect_roots {
            return Err("roots changed".into());
        }
        let n = c.u64()? as usize;
        if n > 200_000_000 {
            return Err("absurd entry count".into());
        }
        let mut idx = Index::with_capacity(roots, n);
        idx.last_scan = last_scan;
        for _ in 0..n {
            let plen = c.u16()? as usize;
            let name_off = c.u16()?;
            let fl = c.take(2)?;
            let (flags, depth) = (fl[0], fl[1]);
            let parent = c.u32()?;
            let mtime = c.u32()?;
            let size = c.u64()?;
            let p = std::str::from_utf8(c.take(plen)?).map_err(|e| e.to_string())?;
            if name_off as usize > plen || !p.is_char_boundary(name_off as usize) {
                return Err("bad name offset".into());
            }
            if flags & F_DEAD != 0 || (parent != NONE && parent as usize >= n) {
                return Err("bad entry".into());
            }
            let id = idx.off.len() as u32;
            idx.off.push(idx.arena.len() as u32);
            idx.arena.extend_from_slice(p.as_bytes());
            idx.len.push(plen as u16);
            idx.name_off.push(name_off);
            idx.flags.push(flags);
            idx.depth.push(depth);
            idx.parent.push(parent);
            idx.mtime.push(mtime);
            idx.size.push(size);
            idx.sig
                .add(id, &p.as_bytes()[name_off as usize..], flags & F_DIR != 0);
            idx.sub_end.push(id + 1);
            idx.map.insert(fnv64(p.as_bytes()), id);
            if flags & F_DIR != 0 {
                idx.dirs.push(id);
                idx.ndirs += 1;
            } else {
                idx.files += 1;
            }
        }
        let n = idx.slots();
        idx.finalize_order(n);
        Ok(idx)
    }

    /// Declare that ids `< region` are in depth-first preorder and compute subtree ends.
    /// Verifies contiguity; on any inconsistency the ordered region is disabled (0).
    pub fn finalize_order(&mut self, region: usize) {
        self.ordered_len = 0;
        let n = region.min(self.off.len());
        if n == 0 {
            return;
        }
        let mut end: Vec<u32> = (1..=n as u32).collect();
        let mut cnt = vec![1u32; n];
        for i in (0..n).rev() {
            let p = self.parent[i];
            if p != NONE {
                let p = p as usize;
                if p >= i {
                    return;
                }
                end[p] = end[p].max(end[i]);
                cnt[p] += cnt[i];
            }
        }
        if (0..n).any(|d| end[d] - d as u32 != cnt[d]) {
            return;
        }
        self.sub_end[..n].copy_from_slice(&end);
        self.ordered_len = n;
    }
}

struct HashWriter<'a, W: Write> {
    inner: &'a mut W,
    sum: u64,
}
impl<'a, W: Write> HashWriter<'a, W> {
    fn new(inner: &'a mut W) -> Self {
        HashWriter {
            inner,
            sum: 0xcbf29ce484222325,
        }
    }
}
impl<W: Write> Write for HashWriter<'_, W> {
    fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
        for b in buf {
            self.sum = (self.sum ^ *b as u64).wrapping_mul(0x100000001b3);
        }
        self.inner.write_all(buf)?;
        Ok(buf.len())
    }
    fn flush(&mut self) -> io::Result<()> {
        self.inner.flush()
    }
}

struct Cursor<'a> {
    d: &'a [u8],
    p: usize,
}
impl<'a> Cursor<'a> {
    fn take(&mut self, n: usize) -> Result<&'a [u8], String> {
        let end = self.p.checked_add(n).ok_or("overflow")?;
        let s = self.d.get(self.p..end).ok_or("truncated")?;
        self.p = end;
        Ok(s)
    }
    fn u16(&mut self) -> Result<u16, String> {
        Ok(u16::from_le_bytes(self.take(2)?.try_into().unwrap()))
    }
    fn u32(&mut self) -> Result<u32, String> {
        Ok(u32::from_le_bytes(self.take(4)?.try_into().unwrap()))
    }
    fn u64(&mut self) -> Result<u64, String> {
        Ok(u64::from_le_bytes(self.take(8)?.try_into().unwrap()))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn m(dir: bool) -> Meta {
        Meta {
            dir,
            mtime: 1000,
            size: 5,
        }
    }

    fn sample() -> Index {
        let mut i = Index::new(vec!["/home/u".into()]);
        i.upsert("/home/u/code", m(true));
        i.upsert("/home/u/code/app", m(true));
        i.upsert("/home/u/code/app/main.rs", m(false));
        i.upsert("/home/u/.config", m(true));
        i.upsert("/home/u/.config/foo.toml", m(false));
        i
    }

    #[test]
    fn insert_lookup_flags() {
        let i = sample();
        assert_eq!((i.files(), i.dirs_count()), (2, 3));
        let id = i.lookup("/home/u/code/app/main.rs").unwrap();
        assert_eq!(i.name(id), "main.rs");
        assert_eq!(i.depth[id as usize], 3);
        assert_eq!(i.flags[id as usize] & F_HIDDEN, 0);
        let p = i.parent[id as usize];
        assert_eq!(i.path(p), "/home/u/code/app");
        let h = i.lookup("/home/u/.config/foo.toml").unwrap();
        assert_ne!(i.flags[h as usize] & F_HIDDEN, 0);
        assert!(i.lookup("/nope").is_none());
    }

    #[test]
    fn upsert_updates_and_kind_change() {
        let mut i = sample();
        i.upsert(
            "/home/u/code/app/main.rs",
            Meta {
                dir: false,
                mtime: 7,
                size: 99,
            },
        );
        let id = i.lookup("/home/u/code/app/main.rs").unwrap();
        assert_eq!((i.mtime[id as usize], i.size[id as usize]), (7, 99));
        assert_eq!(i.files(), 2);
        i.upsert("/home/u/code/app/main.rs", m(true));
        assert_eq!((i.files(), i.dirs_count()), (1, 4));
    }

    #[test]
    fn remove_subtree_and_compact() {
        let mut i = sample();
        assert_eq!(i.remove("/home/u/code"), 3);
        assert_eq!((i.files(), i.dirs_count()), (1, 1));
        assert!(i.lookup("/home/u/code/app").is_none());
        // sibling with a shared prefix must survive
        i.upsert("/home/u/codex", m(true));
        i.upsert("/home/u/codex/a", m(false));
        assert_eq!(i.remove("/home/u/code"), 0);
        assert!(i.lookup("/home/u/codex/a").is_some());
        i.compact();
        assert_eq!(i.slots(), 4);
        let a = i.lookup("/home/u/codex/a").unwrap();
        assert_eq!(i.path(i.parent[a as usize]), "/home/u/codex");
    }

    #[test]
    fn save_load_roundtrip_and_corruption() {
        let dir = std::env::temp_dir().join(format!("wxq-idx-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let f = dir.join("index.bin");
        let mut i = sample();
        i.remove("/home/u/.config");
        i.last_scan = 1234;
        i.save(&f).unwrap();
        let roots = vec!["/home/u".to_string()];
        let l = Index::load(&f, &roots).unwrap();
        assert_eq!(l.live(), 3);
        assert_eq!(l.last_scan, 1234);
        let id = l.lookup("/home/u/code/app/main.rs").unwrap();
        assert_eq!(l.path(l.parent[id as usize]), "/home/u/code/app");
        assert!(Index::load(&f, &["/other".to_string()]).is_err());
        let mut data = std::fs::read(&f).unwrap();
        data[20] ^= 0xff;
        std::fs::write(&f, data).unwrap();
        assert!(Index::load(&f, &roots).is_err());
        let _ = std::fs::remove_dir_all(&dir);
    }
}
