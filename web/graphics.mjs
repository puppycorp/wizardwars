import {Game} from './simulation.mjs';
import {copyAsset, loadAssets} from './assets.mjs';

export async function loadGame(canvas, progress) {
  const gl = canvas.getContext('webgl2', {alpha: false, antialias: false, depth: false});
  if (!gl) throw Error('This browser needs WebGL 2 to play. Enable hardware acceleration and reload.');
  const assets = await loadAssets(progress);
  const device = new Graphics(gl, assets);
  const game = new Game(assets.get('game.wasm'), device);
  game.wasm.web_graphics(BigInt(Math.max(...Array.from(assets.values(), a => a.byteLength || 0))));
  assets.clear();
  return {game, device};
}

// Each material uses the binding indices from the SetaScript stages. Meshes
// have the same packed vertex layouts as the native renderer.
class Graphics {
  constructor(gl, assets) {
    this.gl = gl;
    this.assets = assets;
    this.meshes = [null];
    this.textures = [null, null];
    this.fields = [];
    this.blocks = [];
    this.programs = new Map();
    const debug = gl.getExtension('WEBGL_debug_renderer_info');
    const renderer = debug && gl.getParameter(debug.UNMASKED_RENDERER_WEBGL);
    this.software = /swiftshader|llvmpipe|softpipe|software/i.test(renderer);
    this.hdr = Boolean(gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float'));
    this.format = this.hdr ? gl.RGBA16F : gl.RGBA8;
    this.shadowSize = this.software ? 1024 : Math.min(2048, gl.getParameter(gl.MAX_TEXTURE_SIZE));
    this.samples = this.software ? 0 : gl.getInternalformatParameter(gl.RENDERBUFFER, this.format, gl.SAMPLES)
      .find(n => n <= 4 && n >= 2) || 0;
    gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);
    this.compile(1, 'stone');
    this.compile(2, 'model');
    this.compile(3, 'sky');
    this.compile(4, 'ribbon');
    this.compile(5, 'hud');
    this.compile(6, 'fullscreen', 'bloom');
    this.compile(7, 'fullscreen', 'finish');
    this.compile(8, 'fire');
    this.compile(9, 'fullscreen', 'plume');
    this.compile(11, 'depth');
    this.compile(12, 'model', 'depth');
    this.link();
  }

  frameReady() {
    if (!this.fence) return true;
    const gl = this.gl;
    if (gl.clientWaitSync(this.fence, 0, 0) === gl.TIMEOUT_EXPIRED) return false;
    gl.deleteSync(this.fence);
    this.fence = null;
    return true;
  }

  submitted() {
    this.fence = this.gl.fenceSync(this.gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
  }

  compile(id, vertex, fragment = vertex) {
    const gl = this.gl;
    const program = gl.createProgram();
    const shaders = [];
    for (const [type, name] of [[gl.VERTEX_SHADER, vertex + '-vertex'], [gl.FRAGMENT_SHADER, fragment + '-fragment']]) {
      const shader = gl.createShader(type);
      gl.shaderSource(shader, this.assets.get('shaders.json')[name]);
      gl.compileShader(shader);
      gl.attachShader(program, shader);
      shaders.push(shader);
    }
    gl.linkProgram(program);
    this.programs.set(id, {program, shaders, vertex, fragment});
  }

  link() {
    const gl = this.gl;
    for (const {program, shaders, vertex, fragment} of this.programs.values()) {
      if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
        const details = shaders.map(s => gl.getShaderInfoLog(s)).join(' ') + gl.getProgramInfoLog(program);
        console.error(vertex, fragment, details);
        throw Error('Unable to build the ' + fragment + ' material on this graphics device.');
      }
      for (const s of shaders) gl.deleteShader(s);
      gl.useProgram(program);
      for (let i = 0; i < gl.getProgramParameter(program, gl.ACTIVE_UNIFORM_BLOCKS); i++) {
        const name = gl.getActiveUniformBlockName(program, i);
        const binding = Number(name.slice('sw_block'.length));
        gl.uniformBlockBinding(program, i, binding);
        if (!this.blocks[binding]) {
          this.blocks[binding] = gl.createBuffer();
          gl.bindBufferBase(gl.UNIFORM_BUFFER, binding, this.blocks[binding]);
        }
      }
      for (const unit of [0, 2, 6, 8, 12, 14]) {
        const sampler = gl.getUniformLocation(program, 'sw_r' + (4000 + unit));
        if (sampler !== null) gl.uniform1i(sampler, unit);
      }
    }
  }

  mesh(stride) {
    const gl = this.gl;
    const vao = gl.createVertexArray();
    const buffer = gl.createBuffer();
    gl.bindVertexArray(vao);
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
    for (const index of [0, 1, 2]) gl.enableVertexAttribArray(index);
    if (stride === 16) {
      gl.vertexAttribPointer(0, 3, gl.SHORT, false, 16, 0);
      gl.vertexAttribPointer(1, 3, gl.SHORT, true, 16, 6);
      gl.vertexAttribPointer(2, 4, gl.UNSIGNED_BYTE, true, 16, 12);
    } else {
      gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 36, 0);
      gl.vertexAttribPointer(1, 3, gl.FLOAT, false, 36, 12);
      gl.vertexAttribPointer(2, 2, gl.FLOAT, false, 36, 24);
      gl.enableVertexAttribArray(3);
      gl.vertexAttribIPointer(3, 1, gl.UNSIGNED_INT, 36, 32);
    }
    return this.meshes.push({vao, buffer, stride}) - 1;
  }

  bind(material, pass) {
    const gl = this.gl;
    gl.useProgram(this.programs.get(material + (pass === 2 ? 10 : 0)).program);
    if (pass === 1) gl.enable(gl.BLEND);
    else gl.disable(gl.BLEND);
    if (material <= 4 || material === 8) gl.enable(gl.DEPTH_TEST);
    else gl.disable(gl.DEPTH_TEST);
    gl.depthMask(material <= 3 && pass !== 1);
  }

  block(binding, data) {
    const gl = this.gl;
    gl.bindBuffer(gl.UNIFORM_BUFFER, this.blocks[binding]);
    gl.bufferData(gl.UNIFORM_BUFFER, data, gl.STREAM_DRAW);
  }

  texture(unit, tex) {
    const gl = this.gl;
    gl.activeTexture(gl.TEXTURE0 + unit);
    gl.bindTexture(gl.TEXTURE_2D, tex);
  }

  map(width, height, data, font = false) {
    const gl = this.gl, target = gl.TEXTURE_2D;
    const texture = gl.createTexture();
    this.texture(0, texture);
    gl.texImage2D(target, 0, font ? gl.R8 : gl.RGBA8, width, height, 0,
      font ? gl.RED : gl.RGBA, gl.UNSIGNED_BYTE, data);
    gl.texParameteri(target, gl.TEXTURE_MIN_FILTER, font ? gl.LINEAR : gl.LINEAR_MIPMAP_LINEAR);
    gl.texParameteri(target, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    if (!font) gl.generateMipmap(target);
    return this.textures.push(texture) - 1;
  }

  target(width, height, depthOnly = false, format = this.format) {
    const gl = this.gl, t = gl.TEXTURE_2D;
    const texture = gl.createTexture();
    this.texture(0, texture);
    gl.texStorage2D(t, 1, depthOnly ? gl.DEPTH_COMPONENT24 : format, width, height);
    gl.texParameteri(t, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(t, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(t, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(t, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    const fb = gl.createFramebuffer();
    gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
    if (depthOnly) {
      gl.texParameteri(t, gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE);
      gl.texParameteri(t, gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, t, texture, 0);
      gl.drawBuffers([gl.NONE]);
      gl.readBuffer(gl.NONE);
    } else {
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, t, texture, 0);
    }
    this.checkTarget();
    return {fb, width, height, texture};
  }

  checkTarget() {
    const gl = this.gl;
    if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) {
      throw Error('This device could not create the game display.');
    }
  }

  resize(w, h) {
    const gl = this.gl;
    if (this.world?.width === w && this.world?.height === h) return;
    if (this.world) {
      for (const target of [this.resolved, this.highlights, this.opaque]) {
        if (!target) continue;
        gl.deleteTexture(target.texture);
        gl.deleteFramebuffer(target.fb);
      }
      if (this.samples) gl.deleteFramebuffer(this.world.fb);
      for (const buffer of this.buffers) gl.deleteRenderbuffer(buffer);
    }
    this.resolved = this.target(w, h);
    this.opaque = null;
    const bw = Math.ceil(w / 4), bh = Math.ceil(h / 4);
    this.highlights = this.target(bw, bh);
    this.sizes = new Float32Array([w, h, bw, bh]);
    this.world = {width: w, height: h, fb: this.samples ? gl.createFramebuffer() : this.resolved.fb};
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.world.fb);
    this.buffers = [];
    const attach = (format, point) => {
      const rb = gl.createRenderbuffer();
      gl.bindRenderbuffer(gl.RENDERBUFFER, rb);
      gl.renderbufferStorageMultisample(gl.RENDERBUFFER, this.samples, format, w, h);
      gl.framebufferRenderbuffer(gl.FRAMEBUFFER, point, gl.RENDERBUFFER, rb);
      this.buffers.push(rb);
    };
    if (this.samples) attach(this.format, gl.COLOR_ATTACHMENT0);
    attach(gl.DEPTH_COMPONENT24, gl.DEPTH_ATTACHMENT);
    this.checkTarget();
  }

  begin(target) {
    const gl = this.gl;
    gl.bindFramebuffer(gl.FRAMEBUFFER, target.fb);
    gl.viewport(0, 0, target.width, target.height);
    gl.depthMask(true);
    gl.clear(gl.DEPTH_BUFFER_BIT | (target === this.shadow ? 0 : gl.COLOR_BUFFER_BIT));
  }

  screen(mat) {
    const gl = this.gl;
    this.bind(mat, 0);
    gl.bindVertexArray(null);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }

  resolve(target) {
    const gl = this.gl, {width, height} = this.world;
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, this.world.fb);
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, target.fb);
    gl.blitFramebuffer(0, 0, width, height, 0, 0, width, height, gl.COLOR_BUFFER_BIT, gl.NEAREST);
  }

  fireDepth() {
    const gl = this.gl;
    // Without MSAA the world renders directly to resolved. Never sample
    // that attachment while it is also the destination of the draw.
    const copy = this.samples ? this.resolved : (this.opaque ??= this.target(this.world.width, this.world.height));
    this.resolve(copy);
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.world.fb);
    this.texture(2, copy.texture);
    this.block(4, this.sizes);
  }

  finish() {
    const gl = this.gl, {width, height} = this.world;
    if (this.samples) this.resolve(this.resolved);
    this.begin(this.highlights);
    this.texture(0, this.resolved.texture);
    this.block(4, this.sizes);
    this.screen(6);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.viewport(0, 0, width, height);
    this.texture(2, this.highlights.texture);
    this.screen(7);
  }

  // See web/client.flex for the device calls. All dimensions, mesh offsets
  // and shader bindings originate in the game module.
  call(code, a, b, c, d, e) {
    const gl = this.gl;
    const assetName = () => this.game.text(a).split('/').pop();
    switch (code) {
      case 1000: return this.assets.get(assetName()).length;
      case 1001: {
        const name = assetName();
        copyAsset(name, this.assets.get(name), this.game.bytes(b, c));
        break;
      }
      case 1002: return this.mesh(a);
      case 1003: {
        const mesh = this.meshes[a];
        gl.bindBuffer(gl.ARRAY_BUFFER, mesh.buffer);
        gl.bufferData(gl.ARRAY_BUFFER, this.game.bytes(b, c * mesh.stride), d);
        break;
      }
      case 1004:
        this.bind(b, c);
        gl.bindVertexArray(this.meshes[a].vao);
        gl.drawArrays(gl.TRIANGLES, d, e);
        break;
      case 1005:
        gl.deleteVertexArray(this.meshes[a].vao);
        gl.deleteBuffer(this.meshes[a].buffer);
        this.meshes[a] = null;
        break;
      case 1006: this.begin(a === 1 ? this.shadow : this.world); break;
      case 1007: this.block(c, this.game.bytes(d, e)); break;
      case 1008: this.texture(c, this.textures[d]); break;
      case 1009: return this.map(a, b, this.game.bytes(d, e), true);
      case 1010: {
        const rgba = this.assets.get(assetName());
        // Landscape maps are half resolution. Volume slice borders must
        // stay texel-exact, so the flow texture ships at its native size.
        const scale = rgba.length === 4 * b * c ? 1 : 2;
        return this.map(b / scale, c / scale, rgba);
      }
      case 1011: this.screen(a); break;
      case 1012: gl.colorMask(true, true, true, Boolean(a)); break;
      case 1013:
        this.shadow = this.target(this.shadowSize, this.shadowSize, true);
        this.textures[1] = this.shadow.texture;
        break;
      case 1014: this.resize(a, b); break;
      case 1015: this.finish(); break;
      case 1016: this.fireDepth(); break;
      case 1017: {
        const field = this.target(a, b, false, gl.RGBA8);
        const id = this.textures.push(field.texture) - 1;
        this.fields[id] = field;
        return id;
      }
      case 1018:
        this.texture(0, this.textures[a]);
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, b, c, gl.RGBA, gl.UNSIGNED_BYTE, this.game.bytes(d, e));
        break;
      case 1019:
        gl.bindFramebuffer(gl.FRAMEBUFFER, this.fields[a].fb);
        gl.viewport(0, 0, b, c);
        break;
      case 1020:
        gl.deleteFramebuffer(this.fields[a].fb);
        gl.deleteTexture(this.textures[a]);
        this.fields[a] = this.textures[a] = null;
        break;
      default: throw Error('Unknown game device call ' + code);
    }
  }
}
