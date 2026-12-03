/* gl.js - WebGL2 renderer. Same scene description as the Canvas2D path (render.js draw), but painted as instanced quads:
 * one atlas texture, one static terrain texture, and a handful of blend-mode segments (normal / additive / multiply) per frame. */
(function (G) {
  const WW = G.WW = G.WW || {}, N = 128, TS = 16, WORLD = N * TS;
  const VS = `#version 300 es
layout(location=0) in vec2 q; layout(location=1) in vec4 rect; layout(location=2) in vec4 uv; layout(location=3) in vec4 col;
uniform vec2 view; out vec2 vuv; out vec4 vcol;
void main(){ vec2 p = rect.xy + q * rect.zw; gl_Position = vec4(p.x / view.x * 2.0 - 1.0, 1.0 - p.y / view.y * 2.0, 0.0, 1.0); vuv = mix(uv.xy, uv.zw, q); vcol = col; }`;
  const FS = `#version 300 es
precision mediump float; uniform sampler2D tex; in vec2 vuv; in vec4 vcol; out vec4 o;
void main(){ o = texture(tex, vuv) * vcol; }`;
  function sh(gl, type, src) { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s)); return s; }
  function tex(gl, canvas) { const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, canvas);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE); return t; }

  function PaintGL(r) {
    const gl = this.gl = r.gl; this.r = r; this.cap = 16384; this.f = new Float32Array(this.cap * 12); this.n = 0; this.segs = []; this.mode = 'n'; this.segStart = 0; this.cache = new Map(); this.stat = { draws: 0, inst: 0 };
    const p = this.prog = gl.createProgram(); gl.attachShader(p, sh(gl, gl.VERTEX_SHADER, VS)); gl.attachShader(p, sh(gl, gl.FRAGMENT_SHADER, FS)); gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p));
    this.uView = gl.getUniformLocation(p, 'view'); this.vao = gl.createVertexArray(); gl.bindVertexArray(this.vao);
    const qb = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, qb); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([0, 0, 1, 0, 0, 1, 1, 1]), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    this.ib = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, this.ib); gl.bufferData(gl.ARRAY_BUFFER, this.f.byteLength, gl.DYNAMIC_DRAW);
    for (let k = 0; k < 3; k++) { gl.enableVertexAttribArray(1 + k); gl.vertexAttribPointer(1 + k, 4, gl.FLOAT, false, 48, k * 16); gl.vertexAttribDivisor(1 + k, 1); }
    // atlas (+1 white row for solid-colour rects)
    const A = WW.Art.atlas, c = document.createElement('canvas'); c.width = A.width; c.height = A.height + 1; const g = c.getContext('2d'); g.drawImage(A, 0, 0); g.fillStyle = '#fff'; g.fillRect(0, A.height, A.width, 1);
    this.aw = c.width; this.ah = c.height; this.atlasTex = tex(gl, c); this.cu = (A.width - 0.5) / this.aw; this.cv = (A.height + 0.5) / this.ah; this.baseTex = null;
    gl.disable(gl.DEPTH_TEST); gl.enable(gl.BLEND);
  }
  PaintGL.prototype = {
    setBase(canvas) { const gl = this.gl; if (this.baseTex) gl.deleteTexture(this.baseTex); this.baseTex = tex(gl, canvas); this.baseSize = canvas.width; },
    fr(name) { let f = this.cache.get(name); if (f === undefined) { const a = WW.Art.frames[name]; f = a ? { w: a[2], h: a[3], u0: a[0] / this.aw, v0: a[1] / this.ah, u1: (a[0] + a[2]) / this.aw, v1: (a[1] + a[3]) / this.ah } : null; this.cache.set(name, f); } return f; },
    push(x, y, w, h, u0, v0, u1, v1, r, g, b, a) {
      if (this.n >= this.cap) { const nf = new Float32Array(this.cap * 24); nf.set(this.f); this.f = nf; this.cap *= 2; const gl = this.gl; gl.bindBuffer(gl.ARRAY_BUFFER, this.ib); gl.bufferData(gl.ARRAY_BUFFER, this.f.byteLength, gl.DYNAMIC_DRAW); }
      const f = this.f, o = this.n++ * 12; f[o] = x; f[o + 1] = y; f[o + 2] = w; f[o + 3] = h; f[o + 4] = u0; f[o + 5] = v0; f[o + 6] = u1; f[o + 7] = v1; f[o + 8] = r; f[o + 9] = g; f[o + 10] = b; f[o + 11] = a;
    },
    setMode(m) { if (m !== this.mode) { if (this.n > this.segStart) this.segs.push([this.mode, this.segStart, this.n - this.segStart]); this.segStart = this.n; this.mode = m; } },
    begin(bw, bh, ox, oy) { this.n = 0; this.segs.length = 0; this.mode = 'n'; this.segStart = 0; this.bw = bw; this.bh = bh; this.ox = ox; this.oy = oy; },
    spr(name, x, y, a) { const f = this.fr(name); if (f) this.push(x, y, f.w, f.h, f.u0, f.v0, f.u1, f.v1, 1, 1, 1, a === undefined ? 1 : a); },
    frameX(a, x, y, o) { const sc = o.sc || 1, u0 = a[0] / this.aw, u1 = (a[0] + a[2]) / this.aw, v0 = a[1] / this.ah, v1 = (a[1] + a[3]) / this.ah; this.push(x, y, Math.round(a[2] * sc * (o.sw || 1)), Math.round(a[3] * sc * (o.sh || 1)), o.flip ? u1 : u0, o.vflip ? v1 : v0, o.flip ? u0 : u1, o.vflip ? v0 : v1, 1, 1, 1, o.al === undefined ? 1 : o.al); },
    invert(x, y, w, h, a) { this.setMode('i'); this.push(x, y, w, h, this.cu, this.cv, this.cu, this.cv, a, a, a, 1); },
    frame(a, x, y, flip, sc, sw) { sc = sc || 1; const u0 = a[0] / this.aw, u1 = (a[0] + a[2]) / this.aw, v0 = a[1] / this.ah, v1 = (a[1] + a[3]) / this.ah; this.push(x, y, Math.round(a[2] * sc * (sw || 1)), Math.round(a[3] * sc), flip ? u1 : u0, v0, flip ? u0 : u1, v1, 1, 1, 1, 1); },
    rect(x, y, w, h, r, g, b, a) { this.push(x, y, w, h, this.cu, this.cv, this.cu, this.cv, r / 255, g / 255, b / 255, a); },
    additive(on) { this.setMode(on ? 'a' : 'n'); },
    multiply(r, g, b) { this.setMode('m'); this.push(0, 0, this.bw, this.bh, this.cu, this.cv, this.cu, this.cv, Math.max(0, r) / 255, Math.max(0, g) / 255, Math.max(0, b) / 255, 1); },
    strokeRect(x, y, w, h, r, g, b, a) { this.rect(x, y, w, 1, r, g, b, a); this.rect(x, y + h - 1, w, 1, r, g, b, a); this.rect(x, y + 1, 1, h - 2, r, g, b, a); this.rect(x + w - 1, y + 1, 1, h - 2, r, g, b, a); },
    end() {
      const gl = this.gl, R = this.r; this.setMode('n'); gl.viewport(0, 0, R.canvas.width, R.canvas.height); gl.clearColor(6 / 255, 15 / 255, 38 / 255, 1); gl.clear(gl.COLOR_BUFFER_BIT);
      gl.useProgram(this.prog); gl.bindVertexArray(this.vao); gl.uniform2f(this.uView, this.bw, this.bh); gl.activeTexture(gl.TEXTURE0);
      // terrain: one quad, clipped to the world
      const S = this.baseSize, ox = this.ox, oy = this.oy, x0 = Math.max(0, ox), y0 = Math.max(0, oy), x1 = Math.min(S, ox + this.bw), y1 = Math.min(S, oy + this.bh);
      gl.bindBuffer(gl.ARRAY_BUFFER, this.ib); this.point(0);
      let draws = 0;
      if (x1 > x0 && y1 > y0) {
        const t = new Float32Array([x0 - ox, y0 - oy, x1 - x0, y1 - y0, x0 / S, y0 / S, x1 / S, y1 / S, 1, 1, 1, 1]); gl.bufferSubData(gl.ARRAY_BUFFER, 0, t); gl.blendFunc(gl.ONE, gl.ZERO); gl.bindTexture(gl.TEXTURE_2D, this.baseTex); gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, 1); draws++;
      }
      gl.bufferSubData(gl.ARRAY_BUFFER, 0, this.f, 0, this.n * 12); gl.bindTexture(gl.TEXTURE_2D, this.atlasTex);
      for (const [m, st, cnt] of this.segs) {
        if (m === 'n') gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA); else if (m === 'a') gl.blendFunc(gl.SRC_ALPHA, gl.ONE); else if (m === 'i') gl.blendFunc(gl.ONE_MINUS_DST_COLOR, gl.ONE_MINUS_SRC_COLOR); else gl.blendFunc(gl.DST_COLOR, gl.ZERO);
        this.draw(st, cnt); draws++;
      }
      this.stat.draws = draws; this.stat.inst = this.n;
    },
    point(st) { const gl = this.gl, base = st * 48; for (let k = 0; k < 3; k++) gl.vertexAttribPointer(1 + k, 4, gl.FLOAT, false, 48, base + k * 16); },
    draw(st, cnt) {   // instanced draw starting at instance `st`: re-point the instance attributes (no baseInstance in core WebGL2)
      this.point(st); this.gl.drawArraysInstanced(this.gl.TRIANGLE_STRIP, 0, 4, cnt);
    }
  };

  const GL = WW.GLRenderer = function (canvas) {
    const gl = canvas.getContext('webgl2', { antialias: false, alpha: false, powerPreference: 'high-performance', preserveDrawingBuffer: true }); if (!gl) throw new Error('no webgl2');
    this.canvas = canvas; this.gl = gl; this.buf = { width: 0, height: 0 }; this.scale = 2; this.cx = WORLD / 2; this.cy = WORLD / 2; this.base = null; this.parts = []; this.drops = []; this.time = 0; this.rowLists = null; this.sel = null;
    this.mm = document.createElement('canvas'); this.mm.width = this.mm.height = 128; this.mmData = this.mm.getContext('2d').createImageData(128, 128); this.mmFrame = 0; this.painter = new PaintGL(this);
  };
  GL.prototype = Object.create(WW.Renderer.prototype); GL.prototype.constructor = GL;
  GL.prototype.resize = function () { const c = this.canvas; c.width = c.clientWidth; c.height = c.clientHeight; this.buf.width = Math.ceil(c.width / this.scale); this.buf.height = Math.ceil(c.height / this.scale); this.clampCam(); };
  GL.prototype.newWorld = function (w) { this.base = WW.buildBase(w); this.painter.setBase(this.base); this.parts.length = 0; this.mmFrame = 0; };
})(typeof globalThis !== 'undefined' ? globalThis : window);
