import {
  mat3FromMat4UpperLeft,
  mat4LookAt,
  mat4Perspective,
  mat4RotateY,
  hexToRgbNormalized,
} from './mat4.js';
import { GEOMETRY_BUILDERS } from './geometry.js';

export class WebGLAtlasRenderer {
  constructor(canvas) {
    this.canvas = canvas;
    this.gl = canvas.getContext('webgl2', { antialias: true, alpha: false });
    if (!this.gl) {
      throw new Error('WebGL2 is not supported in this browser.');
    }

    this.program = null;
    this.uniformLocations = new Map();
    this.materialUniforms = [];

    this.compareEnabled = false;
    this.splitRatio = 0.5;
    this.programB = null;
    this.uniformLocationsB = new Map();
    this.materialUniformsB = [];

    this.postProgram = null;
    this.postLocations = new Map();
    this.postVao = null;
    this.fbo = null;
    this.fboColorTex = null;
    this.fboDepthRb = null;
    this.fboWidth = 0;
    this.fboHeight = 0;

    this.mesh = null;
    this.currentGeometry = 'sphere';
    this.orbit = { yaw: 0.4, pitch: 0.25, distance: 3.1 };
    this.light = { azimuth: 0.75, elevation: 0.85 };
    this.post = {
      outlineStrength: 0.0,
      outlineThreshold: 0.18,
      kuwaharaMix: 0.0,
      halftoneMix: 0.0,
      bloomStrength: 0.0,
      paperGrain: 0.18,
      vignette: 0.28,
      saturation: 1.05,
      colorTemp: 0.0,
    };
    this.displacement = { mode: 0, amplitude: 0.0 };
    this.autoRotate = true;
    this.modelAngle = 0;

    this._initGL();
    this.setGeometry('sphere');
  }

  _initGL() {
    const { gl } = this;
    gl.enable(gl.DEPTH_TEST);
    gl.enable(gl.CULL_FACE);
    gl.clearColor(0.06, 0.08, 0.11, 1.0);
    this.postVao = gl.createVertexArray();
  }

  _ensureFramebuffer(width, height) {
    if (this.fbo && this.fboWidth === width && this.fboHeight === height) {
      return;
    }
    const { gl } = this;

    if (this.fbo) gl.deleteFramebuffer(this.fbo);
    if (this.fboColorTex) gl.deleteTexture(this.fboColorTex);
    if (this.fboDepthRb) gl.deleteRenderbuffer(this.fboDepthRb);

    const tex = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, tex);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, width, height, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);

    const depthRb = gl.createRenderbuffer();
    gl.bindRenderbuffer(gl.RENDERBUFFER, depthRb);
    gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT24, width, height);

    const fbo = gl.createFramebuffer();
    gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
    gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, depthRb);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);

    this.fbo = fbo;
    this.fboColorTex = tex;
    this.fboDepthRb = depthRb;
    this.fboWidth = width;
    this.fboHeight = height;
  }

  compilePostProgram(vertexSource, fragmentSource) {
    const { gl } = this;
    const vs = this._compileShader(gl.VERTEX_SHADER, vertexSource);
    const fs = this._compileShader(gl.FRAGMENT_SHADER, fragmentSource);

    const prog = gl.createProgram();
    gl.attachShader(prog, vs);
    gl.attachShader(prog, fs);
    gl.linkProgram(prog);

    gl.deleteShader(vs);
    gl.deleteShader(fs);

    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
      const log = gl.getProgramInfoLog(prog);
      gl.deleteProgram(prog);
      throw new Error(`Post-processing shader link failed:\n${log}`);
    }

    if (this.postProgram) {
      gl.deleteProgram(this.postProgram);
    }

    this.postProgram = prog;
    this.postLocations.clear();
    for (const name of [
      'uSceneTex',
      'uTexelSize',
      'uTime',
      'uOutlineStrength',
      'uOutlineThreshold',
      'uKuwaharaMix',
      'uHalftoneMix',
      'uBloomStrength',
      'uPaperGrain',
      'uVignette',
      'uSaturation',
      'uColorTemp',
    ]) {
      this.postLocations.set(name, gl.getUniformLocation(prog, name));
    }
  }

  setGeometry(name) {
    const builder = GEOMETRY_BUILDERS[name];
    if (!builder) return;
    const { gl } = this;

    if (this.mesh) {
      gl.deleteVertexArray(this.mesh.vao);
      gl.deleteBuffer(this.mesh.posBuf);
      gl.deleteBuffer(this.mesh.normBuf);
      gl.deleteBuffer(this.mesh.uvBuf);
      gl.deleteBuffer(this.mesh.idxBuf);
    }

    const data = builder();
    const vao = gl.createVertexArray();
    gl.bindVertexArray(vao);

    const posBuf = this._createBuffer(data.positions, 0, 3);
    const normBuf = this._createBuffer(data.normals, 1, 3);
    const uvBuf = this._createBuffer(data.uvs, 2, 2);

    const idxBuf = gl.createBuffer();
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, idxBuf);
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, data.indices, gl.STATIC_DRAW);

    gl.bindVertexArray(null);

    if (name === 'plane' || name === 'terrain' || name === 'pottery' || name === 'shell' || name === 'ocean' || name === 'terrace' || name === 'foliage' || name === 'trunk' || name === 'basalt' || name === 'crystal') {
      gl.disable(gl.CULL_FACE);
    } else {
      gl.enable(gl.CULL_FACE);
    }

    this.currentGeometry = name;
    this.mesh = { vao, posBuf, normBuf, uvBuf, idxBuf, count: data.indices.length };
  }

  _createBuffer(array, location, size) {
    const { gl } = this;
    const buf = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, buf);
    gl.bufferData(gl.ARRAY_BUFFER, array, gl.STATIC_DRAW);
    gl.enableVertexAttribArray(location);
    gl.vertexAttribPointer(location, size, gl.FLOAT, false, 0, 0);
    return buf;
  }

  _linkMaterialProgram(vertexSource, fragmentSource, uniformSpecs) {
    const { gl } = this;
    const vs = this._compileShader(gl.VERTEX_SHADER, vertexSource);
    const fs = this._compileShader(gl.FRAGMENT_SHADER, fragmentSource);

    const prog = gl.createProgram();
    gl.attachShader(prog, vs);
    gl.attachShader(prog, fs);
    gl.linkProgram(prog);

    gl.deleteShader(vs);
    gl.deleteShader(fs);

    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
      const log = gl.getProgramInfoLog(prog);
      gl.deleteProgram(prog);
      throw new Error(`Shader link failed:\n${log}`);
    }

    const locations = new Map();
    const standardNames = [
      'uModel',
      'uView',
      'uProjection',
      'uNormalMatrix',
      'uTime',
      'uCameraPos',
      'uLightDir',
      'uDisplaceMode',
      'uDisplaceAmp',
    ];
    for (const name of standardNames) {
      locations.set(name, gl.getUniformLocation(prog, name));
    }
    for (const spec of uniformSpecs) {
      locations.set(spec.name, gl.getUniformLocation(prog, spec.name));
    }

    return { prog, locations };
  }

  compileProgram(vertexSource, fragmentSource, uniformSpecs) {
    const { prog, locations } = this._linkMaterialProgram(vertexSource, fragmentSource, uniformSpecs);
    if (this.program) {
      this.gl.deleteProgram(this.program);
    }
    this.program = prog;
    this.uniformLocations = locations;
    this.materialUniforms = uniformSpecs;
  }

  compileCompareProgram(vertexSource, fragmentSource, uniformSpecs) {
    const { prog, locations } = this._linkMaterialProgram(vertexSource, fragmentSource, uniformSpecs);
    if (this.programB) {
      this.gl.deleteProgram(this.programB);
    }
    this.programB = prog;
    this.uniformLocationsB = locations;
    this.materialUniformsB = uniformSpecs;
  }

  _compileShader(type, source) {
    const { gl } = this;
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
      const log = gl.getShaderInfoLog(shader);
      gl.deleteShader(shader);
      const label = type === gl.VERTEX_SHADER ? 'Vertex' : 'Fragment';
      throw new Error(`${label} shader compile error:\n${log}`);
    }
    return shader;
  }

  resize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const width = Math.max(1, Math.floor(this.canvas.clientWidth * dpr));
    const height = Math.max(1, Math.floor(this.canvas.clientHeight * dpr));
    if (this.canvas.width !== width || this.canvas.height !== height) {
      this.canvas.width = width;
      this.canvas.height = height;
    }
  }

  _drawMeshWithProgram(prog, locs, uniforms, shared) {
    const { gl } = this;
    gl.useProgram(prog);
    gl.uniformMatrix4fv(locs.get('uModel'), false, shared.model);
    gl.uniformMatrix4fv(locs.get('uView'), false, shared.view);
    gl.uniformMatrix4fv(locs.get('uProjection'), false, shared.projection);
    gl.uniformMatrix3fv(locs.get('uNormalMatrix'), false, shared.normalMatrix);
    gl.uniform1f(locs.get('uTime'), shared.timeSec);
    gl.uniform3fv(locs.get('uCameraPos'), shared.camPos);
    gl.uniform3fv(locs.get('uLightDir'), shared.lightDir);
    gl.uniform1f(locs.get('uDisplaceMode'), this.displacement.mode);
    gl.uniform1f(locs.get('uDisplaceAmp'), this.displacement.amplitude);

    for (const u of uniforms) {
      const loc = locs.get(u.name);
      if (loc === null || loc === undefined) continue;
      if (u.type === 'float') {
        gl.uniform1f(loc, u.value);
      } else if (u.type === 'color') {
        gl.uniform3fv(loc, hexToRgbNormalized(u.value));
      }
    }

    gl.bindVertexArray(this.mesh.vao);
    gl.drawElements(gl.TRIANGLES, this.mesh.count, gl.UNSIGNED_SHORT, 0);
    gl.bindVertexArray(null);
  }

  render(timeSec, dtSec) {
    const { gl } = this;
    if (!this.program || !this.mesh) return;

    this.resize();
    const w = this.canvas.width;
    const h = this.canvas.height;

    const usePost = Boolean(this.postProgram);
    if (usePost) {
      this._ensureFramebuffer(w, h);
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo);
    } else {
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    }

    gl.viewport(0, 0, w, h);
    gl.enable(gl.DEPTH_TEST);
    if (this.currentGeometry === 'plane' || this.currentGeometry === 'terrain' || this.currentGeometry === 'pottery' || this.currentGeometry === 'shell' || this.currentGeometry === 'ocean' || this.currentGeometry === 'terrace' || this.currentGeometry === 'foliage' || this.currentGeometry === 'trunk' || this.currentGeometry === 'basalt' || this.currentGeometry === 'crystal') {
      gl.disable(gl.CULL_FACE);
    } else {
      gl.enable(gl.CULL_FACE);
    }
    gl.disable(gl.SCISSOR_TEST);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

    if (this.autoRotate) {
      this.modelAngle += dtSec * 0.35;
    }

    const aspect = w / Math.max(1, h);
    const projection = mat4Perspective(Math.PI / 4, aspect, 0.1, 50.0);

    const cosP = Math.cos(this.orbit.pitch);
    const camPos = [
      this.orbit.distance * cosP * Math.sin(this.orbit.yaw),
      this.orbit.distance * Math.sin(this.orbit.pitch),
      this.orbit.distance * cosP * Math.cos(this.orbit.yaw),
    ];
    const view = mat4LookAt(camPos, [0, 0, 0], [0, 1, 0]);
    const model = mat4RotateY(this.modelAngle);
    const normalMatrix = mat3FromMat4UpperLeft(model);

    const cosE = Math.cos(this.light.elevation);
    const lightDir = [
      cosE * Math.sin(this.light.azimuth),
      Math.sin(this.light.elevation),
      cosE * Math.cos(this.light.azimuth),
    ];

    const shared = { model, view, projection, normalMatrix, timeSec, camPos, lightDir };

    if (this.compareEnabled && this.programB) {
      const splitX = Math.floor(w * this.splitRatio);
      gl.enable(gl.SCISSOR_TEST);

      // Left half: Material A
      gl.scissor(0, 0, splitX, h);
      this._drawMeshWithProgram(this.program, this.uniformLocations, this.materialUniforms, shared);

      // Right half: Material B
      gl.scissor(splitX, 0, w - splitX, h);
      this._drawMeshWithProgram(this.programB, this.uniformLocationsB, this.materialUniformsB, shared);

      gl.disable(gl.SCISSOR_TEST);
    } else {
      this._drawMeshWithProgram(this.program, this.uniformLocations, this.materialUniforms, shared);
    }

    if (usePost) {
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, w, h);
      gl.disable(gl.DEPTH_TEST);
      gl.disable(gl.CULL_FACE);

      gl.useProgram(this.postProgram);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, this.fboColorTex);
      gl.uniform1i(this.postLocations.get('uSceneTex'), 0);
      gl.uniform2f(this.postLocations.get('uTexelSize'), 1.0 / w, 1.0 / h);
      gl.uniform1f(this.postLocations.get('uTime'), timeSec);
      gl.uniform1f(this.postLocations.get('uOutlineStrength'), this.post.outlineStrength);
      gl.uniform1f(this.postLocations.get('uOutlineThreshold'), this.post.outlineThreshold);
      gl.uniform1f(this.postLocations.get('uKuwaharaMix'), this.post.kuwaharaMix);
      gl.uniform1f(this.postLocations.get('uHalftoneMix'), this.post.halftoneMix);
      gl.uniform1f(this.postLocations.get('uBloomStrength'), this.post.bloomStrength);
      gl.uniform1f(this.postLocations.get('uPaperGrain'), this.post.paperGrain);
      gl.uniform1f(this.postLocations.get('uVignette'), this.post.vignette);
      gl.uniform1f(this.postLocations.get('uSaturation'), this.post.saturation);
      gl.uniform1f(this.postLocations.get('uColorTemp'), this.post.colorTemp);

      gl.bindVertexArray(this.postVao);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      gl.bindVertexArray(null);
    }
  }
}
