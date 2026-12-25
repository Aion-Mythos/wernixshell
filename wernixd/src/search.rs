//! Query parsing, matching and ranking over an [`Index`].
//!
//! # Matching rules
//! A query is split on whitespace into tokens. `a/b` is shorthand for two tokens in
//! which `a` is *path-only* (it must match an ancestor directory name).
//! Every token must match, and at least one token must match the entry's basename:
//!
//!  * **name match** (case-insensitive): the token is a substring of the basename, or
//!    (tokens of 1+ chars) an *anchored fuzzy* match: a subsequence whose first
//!    character sits at the start of a word (name start, after a separator, camelCase hump);
//!  * **path match**: the token is a substring of the name of any ancestor directory.
//!
//! # How it is fast
//! `Index::sig` holds bit-sliced signatures (letters, word initials, a bigram bloom
//! filter). A token's candidate set is the AND of a few bitmaps (tens of microseconds
//! for 1M entries). Candidates are verified with a cheap byte matcher and ranked;
//! only the best few hundred are re-scored with `nucleo-matcher` (fzf-style scoring)
//! and get highlights.

use crate::index::{is_word_start, Index, F_HIDDEN};
use nucleo_matcher::pattern::{AtomKind, CaseMatching, Normalization, Pattern};
use nucleo_matcher::{Config as NConfig, Matcher, Utf32Str};
use std::cmp::Ordering;
use std::collections::BinaryHeap;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Any,
    File,
    Dir,
}

pub const MAX_TOKENS: usize = 6;
const PATH_ONLY_SCORE: f32 = 24.0;
const HIDDEN_PENALTY: f32 = 30.0;
const DEPTH_PENALTY: f32 = 2.0;
const PARALLEL_MIN_CANDS: usize = 30_000;
const MAX_FRECENCY_BONUS: f32 = 70.0;

pub struct Token {
    pub lower: String,
    chars: usize,
    ascii: bool,
    pat: Option<Pattern>,
    path_only: bool,
}

impl Token {
    fn new(text: &str, path_only: bool) -> Token {
        let chars = text.chars().count();
        Token {
            lower: text.to_lowercase(),
            chars,
            ascii: text.is_ascii(),
            pat: (chars >= 2).then(|| {
                Pattern::new(
                    text,
                    CaseMatching::Smart,
                    Normalization::Smart,
                    AtomKind::Fuzzy,
                )
            }),
            path_only,
        }
    }
}

pub struct Query {
    pub tokens: Vec<Token>,
    pub kind: Kind,
    pub limit: usize,
}

impl Query {
    pub fn parse(text: &str, kind: Kind, limit: usize) -> Query {
        let mut tokens: Vec<Token> = Vec::new();
        for w in text.split_whitespace() {
            let segs: Vec<&str> = w.split('/').filter(|s| !s.is_empty()).collect();
            let trailing = w.ends_with('/');
            for (i, seg) in segs.iter().enumerate() {
                if tokens.len() >= MAX_TOKENS {
                    break;
                }
                tokens.push(Token::new(seg, i + 1 != segs.len() || trailing));
            }
        }
        if tokens.iter().all(|t| t.path_only) {
            for t in tokens.iter_mut() {
                t.path_only = false;
            }
        }
        Query {
            tokens,
            kind,
            limit: limit.max(1),
        }
    }

    pub fn is_empty(&self) -> bool {
        self.tokens.is_empty()
    }
}

#[derive(Clone, Copy, Debug)]
pub struct Hit {
    pub id: u32,
    pub score: f32,
}

struct Item(Hit);
impl PartialEq for Item {
    fn eq(&self, o: &Self) -> bool {
        self.cmp(o) == Ordering::Equal
    }
}
impl Eq for Item {}
impl PartialOrd for Item {
    fn partial_cmp(&self, o: &Self) -> Option<Ordering> {
        Some(self.cmp(o))
    }
}
impl Ord for Item {
    fn cmp(&self, o: &Self) -> Ordering {
        // reversed: the worst hit sits on top of the max-heap
        o.0.score
            .total_cmp(&self.0.score)
            .then_with(|| self.0.id.cmp(&o.0.id))
    }
}

struct TopK {
    k: usize,
    heap: BinaryHeap<Item>,
}
impl TopK {
    fn full(&self) -> bool {
        self.heap.len() >= self.k
    }
    fn min(&self) -> f32 {
        self.heap.peek().map(|i| i.0.score).unwrap_or(f32::MIN)
    }
    fn push(&mut self, h: Hit) {
        if !self.full() {
            self.heap.push(Item(h));
        } else if h.score > self.min() {
            self.heap.pop();
            self.heap.push(Item(h));
        }
    }
}

/// ASCII case-insensitive substring search; `needle_lower` must already be lowercase.
pub fn find_ci(hay: &[u8], needle_lower: &[u8]) -> Option<usize> {
    let n = needle_lower.len();
    if n == 0 || n > hay.len() {
        return None;
    }
    let first = needle_lower[0];
    (0..=hay.len() - n).find(|&i| {
        hay[i].to_ascii_lowercase() == first
            && hay[i + 1..i + n]
                .iter()
                .zip(&needle_lower[1..])
                .all(|(a, b)| a.to_ascii_lowercase() == *b)
    })
}

/// Hint the CPU to load the cache line holding `r` (no-op on other architectures).
#[inline(always)]
fn prefetch<T>(r: &T) {
    #[cfg(target_arch = "x86_64")]
    // SAFETY: prefetch is a pure hint and never faults, whatever the address.
    unsafe {
        std::arch::x86_64::_mm_prefetch(r as *const T as *const i8, std::arch::x86_64::_MM_HINT_T0);
    }
    #[cfg(not(target_arch = "x86_64"))]
    let _ = r;
}

#[inline]
fn bit(v: &[u64], i: usize) -> bool {
    v[i >> 6] >> (i & 63) & 1 != 0
}

struct Ctx {
    recency: Vec<f32>,
    now: i64,
}

struct Cands {
    /// per token: name candidates (empty for path-only tokens)
    n: Vec<Vec<u64>>,
    /// per token: path matches (empty when the query has a single token)
    p: Vec<Vec<u64>>,
}

impl Index {
    /// Run a query. Results are sorted best-first and truncated to `q.limit`.
    pub fn search(&self, q: &Query, now: i64) -> Vec<Hit> {
        if q.is_empty() {
            return vec![];
        }
        let words = self.sig.alive.len();
        let multi = q.tokens.len() > 1;
        // tier 1 = substring candidates, tier 2 adds anchored-fuzzy candidates
        let mut fzs: Vec<Option<Vec<u64>>> = Vec::new();
        let mut c1 = Cands {
            n: Vec::new(),
            p: Vec::new(),
        };
        for t in &q.tokens {
            let (sub, fz) = self.name_cands(t, words);
            let p = if multi {
                self.path_bits(t, &sub, words)
            } else {
                Vec::new()
            };
            c1.n.push(if t.path_only { Vec::new() } else { sub });
            c1.p.push(p);
            fzs.push(if t.path_only { None } else { fz });
        }
        let ctx = Ctx {
            recency: (0..=730)
                .map(|d| 12.0 * (-(d as f32) / 30.0).exp())
                .collect(),
            now,
        };
        let name_toks: Vec<usize> = (0..q.tokens.len())
            .filter(|i| !q.tokens[*i].path_only)
            .collect();
        let pool = (q.limit * 8).max(160);
        let mut top = TopK {
            k: pool,
            heap: BinaryHeap::with_capacity(pool + 1),
        };

        let (ids1, bits1) = self.collect_ids(q, &c1, &name_toks, None);
        let (hits1, matched1) = self.verify_all(&ids1, q, &c1, &ctx, pool);
        for h in hits1 {
            top.push(h);
        }
        let mut cands = c1;
        // enough substring hits? then skip the (weaker, slower) fuzzy tier
        if matched1 < q.limit * 3 && fzs.iter().any(Option::is_some) {
            let n2: Vec<Vec<u64>> = cands
                .n
                .iter()
                .zip(&fzs)
                .map(|(sub, fz)| match fz {
                    Some(fz) => sub.iter().zip(fz).map(|(a, b)| a | b).collect(),
                    None => sub.clone(),
                })
                .collect();
            let c2 = Cands {
                n: n2,
                p: std::mem::take(&mut cands.p),
            };
            let (ids2, _) = self.collect_ids(q, &c2, &name_toks, Some(&bits1));
            let (hits2, _) = self.verify_all(&ids2, q, &c2, &ctx, pool);
            for h in hits2 {
                top.push(h);
            }
            cands = c2;
        }

        // second phase: precise nucleo scoring of the best candidates
        let mut m = Matcher::new(NConfig::DEFAULT);
        let mut buf = Vec::new();
        let mut out: Vec<Hit> = top
            .heap
            .into_iter()
            .map(|i| {
                let id = i.0.id;
                let s = self
                    .eval(id, q, &cands, &ctx, &mut m, &mut buf, true)
                    .map(|s| s + self.boost.get(&id).copied().unwrap_or(0.0))
                    .unwrap_or(i.0.score);
                Hit { id, score: s }
            })
            .collect();
        out.sort_by(|a, b| {
            b.score
                .total_cmp(&a.score)
                .then_with(|| self.path(a.id).len().cmp(&self.path(b.id).len()))
                .then_with(|| a.id.cmp(&b.id))
        });
        out.truncate(q.limit);
        out
    }

    /// AND the per-token bitmaps into the candidate id list (and the candidate bitmap).
    /// `skip` removes ids that an earlier pass already handled.
    fn collect_ids(
        &self,
        q: &Query,
        c: &Cands,
        name_toks: &[usize],
        skip: Option<&[u64]>,
    ) -> (Vec<u32>, Vec<u64>) {
        let words = self.sig.alive.len();
        let multi = q.tokens.len() > 1;
        let mut ids: Vec<u32> = Vec::new();
        let mut bits = vec![0u64; words];
        for w in 0..words {
            let mut v = self.sig.alive[w];
            match q.kind {
                Kind::Any => {}
                Kind::File => v &= !self.sig.dirs[w],
                Kind::Dir => v &= self.sig.dirs[w],
            }
            for (ti, t) in q.tokens.iter().enumerate() {
                if v == 0 {
                    break;
                }
                v &= if t.path_only {
                    c.p[ti][w]
                } else if multi {
                    c.n[ti][w] | c.p[ti][w]
                } else {
                    c.n[ti][w]
                };
            }
            if multi && v != 0 {
                v &= name_toks.iter().fold(0, |a, &ti| a | c.n[ti][w]);
            }
            bits[w] = v;
            if let Some(s) = skip {
                v &= !s[w];
            }
            while v != 0 {
                ids.push((w * 64 + v.trailing_zeros() as usize) as u32);
                v &= v - 1;
            }
        }
        (ids, bits)
    }

    /// `verify`, split over a few threads when there are many candidates.
    fn verify_all(
        &self,
        ids: &[u32],
        q: &Query,
        c: &Cands,
        ctx: &Ctx,
        pool: usize,
    ) -> (Vec<Hit>, usize) {
        let threads = if ids.len() >= PARALLEL_MIN_CANDS {
            std::thread::available_parallelism()
                .map(|n| n.get().min(4))
                .unwrap_or(1)
        } else {
            1
        };
        let chunk = ids.len().div_ceil(threads).max(1);
        let parts: Vec<(Vec<Hit>, usize)> = std::thread::scope(|sc| {
            let hs: Vec<_> = ids
                .chunks(chunk)
                .skip(1)
                .map(|part| sc.spawn(move || self.verify(part, q, c, ctx, pool)))
                .collect();
            let first = ids.chunks(chunk).next().unwrap_or(&[]);
            let mut v = vec![self.verify(first, q, c, ctx, pool)];
            v.extend(hs.into_iter().filter_map(|h| h.join().ok()));
            v
        });
        let matched = parts.iter().map(|p| p.1).sum();
        (parts.into_iter().flat_map(|p| p.0).collect(), matched)
    }

    /// Evaluate candidate ids and keep the best `pool`.
    fn verify(
        &self,
        ids: &[u32],
        q: &Query,
        cands: &Cands,
        ctx: &Ctx,
        pool: usize,
    ) -> (Vec<Hit>, usize) {
        let mut m = Matcher::new(NConfig::DEFAULT);
        let mut buf = Vec::new();
        let mut top = TopK {
            k: pool,
            heap: BinaryHeap::with_capacity(pool + 1),
        };
        let mut matched = 0usize;
        for (k, &id) in ids.iter().enumerate() {
            if let Some(&a) = ids.get(k + 16) {
                self.prefetch_meta(a);
            }
            if let Some(&a) = ids.get(k + 8) {
                self.prefetch_name(a);
            }
            if let Some(s) = self.eval(id, q, cands, ctx, &mut m, &mut buf, false) {
                matched += 1;
                let s = if !self.boost.is_empty()
                    && (!top.full() || s + MAX_FRECENCY_BONUS > top.min())
                {
                    s + self.boost.get(&id).copied().unwrap_or(0.0)
                } else {
                    s
                };
                top.push(Hit { id, score: s });
            }
        }
        (top.heap.into_iter().map(|i| i.0).collect(), matched)
    }

    #[inline]
    fn prefetch_meta(&self, id: u32) {
        let i = id as usize;
        prefetch(&self.off[i]);
        prefetch(&self.len[i]);
        prefetch(&self.name_off[i]);
        prefetch(&self.flags[i]);
        prefetch(&self.depth[i]);
        prefetch(&self.mtime[i]);
    }

    #[inline]
    fn prefetch_name(&self, id: u32) {
        let i = id as usize;
        let s = self.off[i] as usize;
        let e = (s + self.len[i] as usize).saturating_sub(1);
        prefetch(&self.arena[s]);
        prefetch(&self.arena[e.min(self.arena.len() - 1)]);
    }

    /// Superset bitmap of entries whose basename may match `t`.
    fn name_cands(&self, t: &Token, words: usize) -> (Vec<u64>, Option<Vec<u64>>) {
        let sig = &self.sig;
        let tb = t.lower.as_bytes();
        // letter presence (every mapped char of the token must occur)
        let mut lm = crate::index::char_mask(tb);
        let mut letters: Vec<usize> = Vec::new();
        while lm != 0 {
            letters.push(lm.trailing_zeros() as usize);
            lm &= lm - 1;
        }
        let and_letters = |v: &mut Vec<u64>| {
            for &c in &letters {
                for (x, y) in v.iter_mut().zip(&sig.letters[c]) {
                    *x &= *y;
                }
            }
        };
        if !t.ascii {
            // non-ASCII tokens go through nucleo: letters are the only safe prefilter
            let mut v = vec![!0u64; words];
            and_letters(&mut v);
            return (v, None);
        }
        // anchored fuzzy: word-initial first char + all letters present
        let mut anchored = vec![!0u64; words];
        let first_bit = crate::index::char_mask(&tb[..1]);
        if first_bit != 0 {
            let c = first_bit.trailing_zeros() as usize;
            for (x, y) in anchored.iter_mut().zip(&sig.inits[c]) {
                *x &= *y;
            }
        }
        and_letters(&mut anchored);
        if t.chars < 2 {
            // single characters only match at the start of a word
            return (anchored, None);
        }
        // substring: every adjacent byte pair present in the bloom slices + letters
        let mut sub = vec![!0u64; words];
        for pair in tb.windows(2) {
            let k = crate::index::bloom_slot(pair[0], pair[1]);
            for (x, y) in sub.iter_mut().zip(&sig.bloom[k]) {
                *x &= *y;
            }
        }
        and_letters(&mut sub);
        (sub, Some(anchored))
    }

    fn dir_name_has(&self, d: u32, t: &Token) -> bool {
        if t.ascii {
            find_ci(self.name(d).as_bytes(), t.lower.as_bytes()).is_some()
        } else {
            self.name(d).to_lowercase().contains(&t.lower)
        }
    }

    /// Bitmap of entries lying below a directory whose name contains `t`.
    fn path_bits(&self, t: &Token, n: &[u64], words: usize) -> Vec<u64> {
        let own: Vec<u32> = self
            .dirs
            .iter()
            .copied()
            .filter(|&d| bit(&self.sig.alive, d as usize) && bit(n, d as usize))
            .filter(|&d| self.dir_name_has(d, t))
            .collect();
        let mut p = vec![0u64; words];
        if own.is_empty() {
            return p;
        }
        let mut covered = 0usize;
        for &d in &own {
            let d = d as usize;
            if d < covered || d >= self.ordered_len {
                continue;
            }
            let end = self.sub_end[d] as usize;
            for i in d + 1..end {
                p[i >> 6] |= 1 << (i & 63);
            }
            covered = covered.max(end);
        }
        if self.ordered_len < self.slots() {
            let mut h = vec![0u64; words];
            for &d in &own {
                h[d as usize >> 6] |= 1 << (d & 63);
            }
            for i in self.ordered_len..self.slots() {
                let mut a = self.parent[i];
                let mut steps = 0;
                while a != crate::index::NONE && steps < 64 {
                    if bit(&h, a as usize) {
                        p[i >> 6] |= 1 << (i & 63);
                        break;
                    }
                    a = self.parent[a as usize];
                    steps += 1;
                }
            }
        }
        p
    }

    /// Cheap exact name check. `Some(score)` if the token matches the basename.
    fn cheap_match(&self, id: u32, t: &Token, m: &mut Matcher, buf: &mut Vec<char>) -> Option<f32> {
        let name = self.name(id);
        if !t.ascii {
            return match &t.pat {
                Some(p) => p
                    .score(Utf32Str::new(name, buf), m)
                    .map(|s| s as f32 + t.chars as f32),
                None => name.to_lowercase().contains(&t.lower).then_some(40.0),
            };
        }
        let nb = name.as_bytes();
        let tb = t.lower.as_bytes();
        if t.chars >= 2 {
            if let Some(pos) = find_ci(nb, tb) {
                let base = if pos == 0 {
                    60.0
                } else if is_word_start(nb, pos) {
                    45.0
                } else {
                    30.0
                };
                return Some(base + 4.0 * t.chars as f32);
            }
        }
        let p =
            (0..nb.len()).find(|&p| is_word_start(nb, p) && nb[p].to_ascii_lowercase() == tb[0])?;
        let mut q = p + 1;
        let mut last = p;
        for &c in &tb[1..] {
            while q < nb.len() && nb[q].to_ascii_lowercase() != c {
                q += 1;
            }
            if q >= nb.len() {
                return None;
            }
            last = q;
            q += 1;
        }
        let gaps = (last - p + 1) - t.chars;
        Some(if t.chars == 1 {
            35.0
        } else {
            25.0 + 4.0 * t.chars as f32 - gaps.min(20) as f32
        })
    }

    #[allow(clippy::too_many_arguments)]
    fn eval(
        &self,
        id: u32,
        q: &Query,
        c: &Cands,
        ctx: &Ctx,
        m: &mut Matcher,
        buf: &mut Vec<char>,
        precise: bool,
    ) -> Option<f32> {
        let i = id as usize;
        let multi = q.tokens.len() > 1;
        let mut total = 0f32;
        let mut name_hit = false;
        let mut first_name_tok: Option<usize> = None;
        for (ti, t) in q.tokens.iter().enumerate() {
            if !t.path_only && bit(&c.n[ti], i) {
                if let Some(cheap) = self.cheap_match(id, t, m, buf) {
                    let s = match (&t.pat, precise && t.ascii) {
                        (Some(p), true) => p
                            .score(Utf32Str::new(self.name(id), buf), m)
                            .map(|s| s as f32 + t.chars as f32)
                            .unwrap_or(cheap),
                        _ => cheap,
                    };
                    total += s;
                    name_hit = true;
                    first_name_tok.get_or_insert(ti);
                    continue;
                }
            }
            if multi && bit(&c.p[ti], i) {
                total += PATH_ONLY_SCORE + t.chars as f32;
            } else {
                return None;
            }
        }
        if !name_hit {
            return None;
        }
        if let Some(ti) = first_name_tok {
            let t = &q.tokens[ti];
            let name = self.name(id).as_bytes();
            let fl = t.lower.as_bytes();
            if t.ascii && name.len() >= fl.len() && name[..fl.len()].eq_ignore_ascii_case(fl) {
                total += 35.0;
                if q.tokens.len() == 1 {
                    if name.len() == fl.len() {
                        total += 60.0;
                    } else if name[fl.len()] == b'.' {
                        total += 40.0;
                    }
                }
            }
        }
        total -= DEPTH_PENALTY * (self.depth[i].min(10) as f32);
        if self.flags[i] & F_HIDDEN != 0 {
            total -= HIDDEN_PENALTY;
        }
        let age_days = ((ctx.now - self.mtime[i] as i64) / 86400).clamp(0, 730);
        total += ctx.recency[age_days as usize];
        Some(total)
    }

    /// Highlighted char ranges (half-open, in characters) inside the entry's basename.
    pub fn highlight(&self, id: u32, q: &Query) -> Vec<[u32; 2]> {
        let name = self.name(id);
        let nb = name.as_bytes();
        let mut m = Matcher::new(NConfig::DEFAULT);
        let mut buf = Vec::new();
        let mut idx: Vec<u32> = Vec::new();
        for t in q.tokens.iter().filter(|t| !t.path_only) {
            if let Some(p) = &t.pat {
                let mut one = Vec::new();
                if p.indices(Utf32Str::new(name, &mut buf), &mut m, &mut one)
                    .is_some()
                {
                    idx.extend(one);
                    continue;
                }
            }
            let pos = if t.chars >= 2 && t.ascii {
                find_ci(nb, t.lower.as_bytes())
            } else if t.ascii {
                (0..nb.len()).find(|&p| {
                    is_word_start(nb, p) && nb[p].to_ascii_lowercase() == t.lower.as_bytes()[0]
                })
            } else {
                name.to_lowercase().find(&t.lower)
            };
            if let Some(pos) = pos.filter(|p| name.is_char_boundary(*p)) {
                let start = name[..pos].chars().count() as u32;
                idx.extend(start..start + t.chars as u32);
            }
        }
        idx.sort_unstable();
        idx.dedup();
        let mut out: Vec<[u32; 2]> = Vec::new();
        for i in idx {
            match out.last_mut() {
                Some(r) if r[1] == i => r[1] = i + 1,
                _ => out.push([i, i + 1]),
            }
        }
        out
    }

    /// Reference implementation for benchmarks: nucleo on every entry's basename,
    /// all tokens must match, no signatures, no path matching.
    pub fn search_baseline(&self, q: &Query) -> usize {
        let mut m = Matcher::new(NConfig::DEFAULT);
        let mut buf = Vec::new();
        let mut hits = 0;
        for id in 0..self.slots() as u32 {
            if !self.is_live(id) {
                continue;
            }
            let h = Utf32Str::new(self.name(id), &mut buf);
            if q.tokens
                .iter()
                .all(|t| t.pat.as_ref().is_some_and(|p| p.score(h, &mut m).is_some()))
            {
                hits += 1;
            }
        }
        hits
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::index::Meta;

    const NOW: i64 = 1_733_380_000;

    fn build(paths: &[(&str, bool)]) -> Index {
        let mut i = Index::new(vec!["/home/u".into()]);
        for (p, d) in paths {
            i.upsert(
                p,
                Meta {
                    dir: *d,
                    mtime: NOW - 400 * 86400,
                    size: 1,
                },
            );
        }
        let n = i.slots();
        i.finalize_order(n);
        i
    }

    fn names(i: &Index, q: &str, kind: Kind) -> Vec<String> {
        let q = Query::parse(q, kind, 20);
        i.search(&q, NOW)
            .iter()
            .map(|h| i.path(h.id).to_string())
            .collect()
    }

    fn sample() -> Index {
        build(&[
            ("/home/u/repos", true),
            ("/home/u/repos/wernixshell", true),
            ("/home/u/repos/wernixshell/main.qml", false),
            ("/home/u/repos/other", true),
            ("/home/u/repos/other/readme.md", false),
            ("/home/u/Documents", true),
            ("/home/u/Documents/report-final.pdf", false),
            ("/home/u/Documents/Resume.pdf", false),
            ("/home/u/.config", true),
            ("/home/u/.config/readme.txt", false),
            ("/home/u/readme.md", false),
        ])
    }

    #[test]
    fn multi_token_name_plus_path() {
        let i = sample();
        let r = names(&i, "rep sh", Kind::Any);
        assert_eq!(r, vec!["/home/u/repos/wernixshell"]);
        // 'sh' must match the entry's own name, 'rep' may match an ancestor
        let r = names(&i, "rep rdm", Kind::Any);
        assert!(r.iter().all(|p| p.contains("readme")), "{r:?}");
        assert_eq!(r.len(), 1);
    }

    #[test]
    fn fuzzy_and_prefix_ranking() {
        let i = sample();
        let r = names(&i, "rdme", Kind::Any);
        assert_eq!(r.len(), 3);
        // shallower, non-hidden readme first, hidden one last
        assert_eq!(r[0], "/home/u/readme.md");
        assert_eq!(r.last().unwrap(), "/home/u/.config/readme.txt");
        // substring in the middle of a word
        assert_eq!(
            names(&i, "shell", Kind::Any)[0],
            "/home/u/repos/wernixshell"
        );
    }

    #[test]
    fn kind_filter_and_case() {
        let i = sample();
        assert!(names(&i, "readme", Kind::Dir).is_empty());
        assert_eq!(
            names(&i, "resume", Kind::File),
            vec!["/home/u/Documents/Resume.pdf"]
        );
    }

    #[test]
    fn short_tokens() {
        let i = sample();
        assert_eq!(
            names(&i, "qm", Kind::Any),
            vec!["/home/u/repos/wernixshell/main.qml"]
        );
        // single char: word-initial only
        let r = names(&i, "m", Kind::Any);
        assert!(r.contains(&"/home/u/repos/wernixshell/main.qml".to_string()));
        assert!(!r.iter().any(|p| p.contains("report")));
        // 'w' is word-initial in wernixshell only
        assert_eq!(names(&i, "w", Kind::Any).len(), 1);
    }

    #[test]
    fn slash_form() {
        let i = sample();
        assert_eq!(
            names(&i, "documents/res", Kind::Any),
            vec!["/home/u/Documents/Resume.pdf"]
        );
        // dir-only slash query falls back to a name search
        assert_eq!(
            names(&i, "documents/", Kind::Any),
            vec!["/home/u/Documents"]
        );
    }

    #[test]
    fn frecency_boost_wins() {
        let mut i = sample();
        let id = i.lookup("/home/u/repos/other/readme.md").unwrap();
        i.set_boost(id, 60.0);
        assert_eq!(
            names(&i, "readme", Kind::File)[0],
            "/home/u/repos/other/readme.md"
        );
    }

    #[test]
    fn highlights() {
        let i = sample();
        let q = Query::parse("rep sh", Kind::Any, 5);
        let id = i.lookup("/home/u/repos/wernixshell").unwrap();
        assert_eq!(i.highlight(id, &q), vec![[6, 8]]);
        let q = Query::parse("main", Kind::Any, 5);
        let id = i.lookup("/home/u/repos/wernixshell/main.qml").unwrap();
        assert_eq!(i.highlight(id, &q), vec![[0, 4]]);
    }

    #[test]
    fn removed_entries_never_match() {
        let mut i = sample();
        i.remove("/home/u/repos");
        assert!(names(&i, "wernix", Kind::Any).is_empty());
    }

    #[test]
    fn unordered_tail_path_matching() {
        // entries inserted after finalize_order (watcher-style) still get path matches
        let mut i = sample();
        let m = Meta {
            dir: true,
            mtime: NOW,
            size: 0,
        };
        i.upsert("/home/u/repos/newproj", m);
        i.upsert("/home/u/repos/newproj/notes.txt", Meta { dir: false, ..m });
        assert_eq!(
            names(&i, "newproj not", Kind::Any),
            vec!["/home/u/repos/newproj/notes.txt"]
        );
        assert_eq!(
            names(&i, "repos not", Kind::Any),
            vec!["/home/u/repos/newproj/notes.txt"]
        );
    }

    #[test]
    fn unicode_names() {
        let i = build(&[("/home/u/Résumé.pdf", false), ("/home/u/日本語.txt", false)]);
        assert_eq!(names(&i, "résumé", Kind::Any).len(), 1);
        assert_eq!(names(&i, "日本", Kind::Any).len(), 1);
    }

    #[test]
    fn agrees_with_baseline_on_substrings() {
        let mut strs = Vec::new();
        for d in 0..30 {
            strs.push((format!("/home/u/d{d}"), true));
            for f in 0..50 {
                strs.push((format!("/home/u/d{d}/file{f}_note.txt"), false));
            }
        }
        let v: Vec<(&str, bool)> = strs.iter().map(|(s, d)| (s.as_str(), *d)).collect();
        let i = build(&v);
        let q = Query::parse("note", Kind::Any, 5000);
        assert_eq!(i.search(&q, NOW).len(), i.search_baseline(&q));
        let q = Query::parse("e17", Kind::Any, 5000);
        assert_eq!(i.search(&q, NOW).len(), 30); // file17_note.txt in each dir
    }
}
