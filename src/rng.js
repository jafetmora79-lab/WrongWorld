/* rng.js - seeded random + value noise (deterministic worlds from a seed string/number) */
(function (G) {
  const WW = G.WW = G.WW || {};
  WW.hashSeed = function (s) { s = String(s); let h = 2166136261; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; };
  WW.mulberry = function (a) { return function () { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; };
  WW.hash2 = function (x, y) { let h = (Math.imul(x | 0, 374761393) + Math.imul(y | 0, 668265263)) | 0; h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; };
  WW.makeNoise = function (rand) {                       // periodic 64x64 lattice, smooth interpolation, fbm helper
    const S = 64, p = new Float32Array(S * S); for (let i = 0; i < p.length; i++) p[i] = rand();
    const g = (x, y) => p[(y & 63) * S + (x & 63)], sm = t => t * t * (3 - 2 * t);
    const v = (x, y) => { const ix = Math.floor(x), iy = Math.floor(y), fx = sm(x - ix), fy = sm(y - iy);
      return (g(ix, iy) * (1 - fx) + g(ix + 1, iy) * fx) * (1 - fy) + (g(ix, iy + 1) * (1 - fx) + g(ix + 1, iy + 1) * fx) * fy; };
    v.fbm = (x, y, o) => { let a = 1, f = 1, s = 0, n = 0; for (let i = 0; i < o; i++) { s += v(x * f, y * f) * a; n += a; a *= 0.5; f *= 2; } return s / n; };
    return v;
  };
})(globalThis);
