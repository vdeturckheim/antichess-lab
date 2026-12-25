use rayon::prelude::*;
use std::{
    env, fs,
    sync::atomic::{AtomicI32, Ordering::Relaxed},
    time::Instant,
};

const TRI: [usize; 11] = [0, 1, 2, 3, 9, 10, 11, 18, 19, 27, 64];
// The first slot uses ten symmetry representatives plus absence.
// Both turns of a placement belong to the same even-sized CPU block.
const N: usize = 11 * 65 * 65 * 65 * 2;
const CHUNK: usize = 4096;
#[repr(C)]
struct Masks {
    attacks: [[u64; 65]; 5],
    allowed: [[u64; 65]; 65],
    transform: [[u32; 65]; 8],
    best: [u32; 65],
    digit: [u32; 65],
}
impl Masks {
    fn new() -> Self {
        let mut m = Self {
            attacks: [[0; 65]; 5],
            allowed: [[!0; 65]; 65],
            transform: [[64; 65]; 8],
            best: [0; 65],
            digit: [0; 65],
        };
        for (i, &s) in TRI.iter().enumerate() {
            m.digit[s] = i as u32;
        }
        for s in 0..64 {
            let (x, y) = ((s % 8) as i32, (s / 8) as i32);
            for a in 0..8 {
                let u = if a & 1 == 0 { x } else { 7 - x };
                let v = if a & 2 == 0 { y } else { 7 - y };
                m.transform[a][s] = if a & 4 == 0 {
                    (8 * v + u) as u32
                } else {
                    (8 * u + v) as u32
                };
            }
            m.best[s] = (0..8).min_by_key(|&a| m.transform[a][s]).unwrap() as u32;
            for t in 0..64 {
                if t == s {
                    continue;
                }
                let dx = (t % 8) as i32 - x;
                let dy = (t / 8) as i32 - y;
                let straight = dx == 0 || dy == 0;
                let diagonal = dx.abs() == dy.abs();
                for (k, ok) in [
                    dx * dx + dy * dy == 5,
                    diagonal,
                    straight,
                    straight || diagonal,
                    dx.abs().max(dy.abs()) == 1,
                ]
                .into_iter()
                .enumerate()
                {
                    if ok {
                        m.attacks[k][s] |= 1u64 << t;
                    }
                }
                if straight || diagonal {
                    for i in 1..dx.abs().max(dy.abs()) {
                        let block = 8 * (y + i * dy.signum()) + x + i * dx.signum();
                        m.allowed[s][block as usize] &= !(1u64 << t);
                    }
                }
            }
        }
        m
    }
}
#[derive(Clone, Copy)]
#[repr(C)]
struct Material {
    kind: [usize; 4],
    side: [usize; 4],
}
impl Material {
    fn new(name: &str) -> Self {
        let n = name.as_bytes();
        assert_eq!(n.len(), 5);
        let (k, side) = if n[2] == b'v' {
            ([0, 3, 1, 4], [0, 1, 0, 1])
        } else {
            assert_eq!(n[3], b'v');
            ([0, 4, 1, 2], [0, 1, 0, 0])
        };
        Self {
            kind: k.map(|i| b"NBRQK".iter().position(|&x| x == n[i]).unwrap()),
            side,
        }
    }
    #[inline(always)]
    fn same(self, i: usize, j: usize) -> bool {
        self.kind[i] == self.kind[j] && self.side[i] == self.side[j]
    }
    #[inline(always)]
    fn key(self, mut p: [usize; 4], turn: usize, m: &Masks) -> u32 {
        let mut a = m.best[p[0]] as usize;
        for i in [2, 3] {
            if self.same(0, i) {
                let b = m.best[p[i]] as usize;
                if m.transform[b][p[i]] < m.transform[a][p[0]] {
                    p.swap(0, i);
                    a = b;
                }
            }
        }
        let mut q = p.map(|s| m.transform[a][s]);
        for (i, j) in [(0, 2), (0, 3), (1, 3), (2, 3)] {
            if self.same(i, j) && q[i] > q[j] {
                q.swap(i, j);
            }
        }
        2 * (m.digit[q[0] as usize] + 11 * (q[1] + 65 * (q[2] + 65 * q[3]))) + turn as u32
    }
}
struct Node {
    id: u32,
    base: u32,
    len: u32,
}
#[derive(Default)]
struct Block {
    nodes: Vec<Node>,
    edges: Vec<u32>,
    done: Vec<(u32, i32)>,
}
impl Block {
    fn expand(&mut self, b: usize, mat: Material, m: &Masks, r: &[AtomicI32]) {
        self.nodes.clear();
        self.edges.clear();
        for id in (b * CHUNK..N.min((b + 1) * CHUNK)).step_by(2) {
            let k = id / 2;
            let p = [TRI[k % 11], k / 11 % 65, k / 715 % 65, k / 46475];
            let mut own = [0u64; 2];
            let mut valid = true;
            for i in 0..4 {
                if p[i] != 64 {
                    let bit = 1u64 << p[i];
                    if (own[0] | own[1]) & bit != 0 {
                        valid = false;
                        break;
                    }
                    own[mat.side[i]] |= bit;
                }
            }
            for (i, j) in [(0, 2), (0, 3), (1, 3), (2, 3)] {
                if mat.same(i, j) && p[i] > p[j] {
                    valid = false;
                }
            }
            if !valid || own == [0, 0] {
                continue;
            }
            if own[0] == 0 || own[1] == 0 {
                let value = if own[0] == 0 { 1 } else { -1 };
                r[id].store(value, Relaxed);
                r[id + 1].store(-value, Relaxed);
                continue;
            }
            let mut attacks = [0u64; 4];
            let mut captures = [false; 2];
            for i in 0..4 {
                let from = p[i];
                let blockers = &m.allowed[from];
                let targets = m.attacks[mat.kind[i]][from]
                    & blockers[p[0]]
                    & blockers[p[1]]
                    & blockers[p[2]]
                    & blockers[p[3]];
                attacks[i] = targets;
                captures[mat.side[i]] |= targets & own[1 - mat.side[i]] != 0;
            }
            for t in 0..2 {
                let base = self.edges.len();
                let mask = if captures[t] { own[1 - t] } else { !own[t] };
                for i in 0..4 {
                    if mat.side[i] != t {
                        continue;
                    }
                    let mut bits = attacks[i] & mask;
                    while bits != 0 {
                        let to = bits.trailing_zeros() as usize;
                        bits &= bits - 1;
                        let mut q = p;
                        if captures[t] {
                            for s in &mut q {
                                if *s == to {
                                    *s = 64;
                                }
                            }
                        }
                        q[i] = to;
                        self.edges.push(mat.key(q, 1 - t, m));
                    }
                }
                let len = self.edges.len() - base;
                if len == 0 {
                    r[id + t].store(1, Relaxed);
                } else {
                    self.nodes.push(Node {
                        id: (id + t) as u32,
                        base: base as u32,
                        len: len as u32,
                    });
                }
            }
        }
    }
    fn update<const SIMD: bool>(&mut self, r: &[AtomicI32], round: i32) -> usize {
        self.done.clear();
        let edges = &mut self.edges;
        self.nodes.retain_mut(|node| {
            let start = node.base as usize;
            let targets = &mut edges[start..start + node.len as usize];
            let mut i = 0;
            let mut len = targets.len();
            let mut win = false;
            // SAFETY: key() has one digit in 0..11, three in 0..65 and
            // a turn bit. Only Block::expand creates edges. No concurrent
            // writes occur until all blocks have finished this round.
            let value = |k: u32| unsafe { r.get_unchecked(k as usize) }.load(Relaxed);
            #[cfg(target_arch = "aarch64")]
            if SIMD {
                use std::arch::aarch64::*;
                while i + 4 <= len {
                    let a = [
                        value(targets[i]),
                        value(targets[i + 1]),
                        value(targets[i + 2]),
                        value(targets[i + 3]),
                    ];
                    let lo = unsafe { vminvq_s32(vld1q_s32(a.as_ptr())) };
                    if lo < 0 {
                        win = true;
                        break;
                    }
                    if lo > 0 {
                        targets.swap(i, len - 1);
                        targets.swap(i + 1, len - 2);
                        targets.swap(i + 2, len - 3);
                        targets.swap(i + 3, len - 4);
                        len -= 4;
                    } else {
                        i += 4;
                    }
                }
            }
            if !win {
                while i < len {
                    let child = value(targets[i]);
                    if child < 0 {
                        win = true;
                        break;
                    }
                    if child > 0 {
                        len -= 1;
                        targets.swap(i, len);
                    } else {
                        i += 1;
                    }
                }
            }
            if win || len == 0 {
                self.done.push((node.id, if win { round } else { -round }));
                false
            } else {
                node.len = len as u32;
                true
            }
        });
        self.done.len()
    }
}
struct Cpu {
    blocks: Vec<Block>,
    r: Vec<AtomicI32>,
}
impl Cpu {
    fn new() -> Self {
        Self {
            blocks: (0..N.div_ceil(CHUNK)).map(|_| Block::default()).collect(),
            r: (0..N).map(|_| AtomicI32::new(0)).collect(),
        }
    }
    fn solve<const SIMD: bool>(&mut self, mat: Material, m: &Masks, out: &mut [i32]) {
        self.r
            .as_mut_slice()
            .par_chunks_mut(CHUNK)
            .for_each(|a| a.iter_mut().for_each(|v| *v.get_mut() = 0));
        let r = &self.r;
        self.blocks
            .par_iter_mut()
            .enumerate()
            .for_each(|(b, block)| block.expand(b, mat, m, r));
        for round in 2.. {
            let done: usize = self
                .blocks
                .par_iter_mut()
                .map(|block| block.update::<SIMD>(r, round))
                .sum();
            if done == 0 {
                break;
            }
            self.blocks.par_iter().for_each(|block| {
                for &(id, v) in &block.done {
                    r[id as usize].store(v, Relaxed);
                }
            });
        }
        out.par_iter_mut()
            .zip(r)
            .for_each(|(o, v)| *o = v.load(Relaxed));
    }
}
#[cfg(feature = "cuda")]
extern "C" {
    fn gpu_init(m: *const Masks, n: usize);
    fn gpu_solve(mat: Material, out: *mut i32);
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert!(
        args.len() >= 5,
        "usage: atlas-bench DIR RUNS cpu,simd,gpu MATERIAL..."
    );
    let dir = &args[1];
    let runs: usize = args[2].parse().unwrap();
    let modes: Vec<_> = args[3].split(',').collect();
    let masks = Masks::new();
    let mut cpu = Cpu::new();
    let mut out = vec![0i32; N];
    let threads = rayon::current_num_threads();
    #[cfg(feature = "cuda")]
    if modes.contains(&"gpu") {
        unsafe {
            gpu_init(&masks, N);
        }
    }
    println!("material,trial,slot,mode,threads,us");
    for name in &args[4..] {
        let mat = Material::new(name);
        let bytes = fs::read(format!("{dir}/{name}.tri")).unwrap();
        assert_eq!(bytes.len(), 2 * N, "wrong reference file size");
        let expected: Vec<_> = bytes
            .as_chunks::<2>()
            .0
            .iter()
            .map(|x| i16::from_le_bytes([x[0], x[1]]) as i32)
            .collect();
        assert_eq!(expected.len(), N);
        for run in 0..=runs {
            for i in 0..modes.len() {
                let mode = modes[(i + run) % modes.len()];
                let start = Instant::now();
                match mode {
                    "cpu" => cpu.solve::<false>(mat, &masks, &mut out),
                    "simd" => cpu.solve::<true>(mat, &masks, &mut out),
                    #[cfg(feature = "cuda")]
                    "gpu" => unsafe { gpu_solve(mat, out.as_mut_ptr()) },
                    _ => panic!("bad mode"),
                }
                let us = start.elapsed().as_micros();
                if let Some(k) = out.iter().zip(&expected).position(|(x, y)| x != y) {
                    panic!("{name} {mode} {k} got {} expected {}", out[k], expected[k]);
                }
                println!("{name},{run},{i},{mode},{threads},{us}");
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn block_respects_mandatory_capture() {
        let m = Masks::new();
        let mat = Material::new("RKvNB");
        // White rook a1, black knight b1, both remaining pieces captured.
        let board = [0, 1, 64, 64];
        let id = 2 * (11 + 11 * 65 * (64 + 65 * 64));
        let r: Vec<_> = (0..N).map(|_| AtomicI32::new(0)).collect();
        let mut b = Block::default();
        b.expand(id / CHUNK, mat, &m, &r);
        let n = b.nodes.iter().find(|n| n.id as usize == id).unwrap();
        assert_eq!(n.len, 1);
        assert_eq!(b.edges[n.base as usize], mat.key([1, 64, 64, 64], 1, &m));
        assert_eq!(mat.key(board, 0, &m) as usize, id);
    }

    #[test]
    fn same_ply_updates_are_deferred() {
        let mut b = Block {
            nodes: vec![
                Node {
                    id: 0,
                    base: 0,
                    len: 2,
                },
                Node {
                    id: 1,
                    base: 2,
                    len: 1,
                },
            ],
            edges: vec![1, 2, 3],
            done: vec![],
        };
        let ranks = [0, 0, 1, 1].map(AtomicI32::new);
        assert_eq!(b.update::<false>(&ranks, 2), 1);
        assert_eq!(b.done, [(1, -2)]);
        assert_eq!(b.nodes[0].len, 1);
        ranks[1].store(-2, Relaxed);
        assert_eq!(b.update::<false>(&ranks, 3), 1);
        assert_eq!(b.done, [(0, 3)]);
    }

    #[test]
    fn interchangeable_knights_and_captures() {
        let m = Masks::new();
        let mat = Material::new("NNNvQ");
        let key = mat.key([63, 50, 64, 17], 0, &m);
        assert_eq!(key, mat.key([64, 50, 17, 63], 0, &m));
        assert_eq!(key, mat.key([0, 13, 64, 46], 0, &m));
        assert!(key < N as u32);
    }
}
