import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { MATERIAL_CATALOG } from '../src/core/catalog.js';
import { composeShaderSource } from '../src/core/shaderComposer.js';
import { getStagePresetForMaterial } from '../src/core/stagePresets.js';
import { exportGodot4Shader } from '../src/core/godotExporter.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const SHADERS_DIR = path.join(ROOT, 'shaders');

async function loadShaderFile(relPath) {
  const fullPath = path.join(SHADERS_DIR, relPath);
  return fs.readFile(fullPath, 'utf8');
}

function stripComments(source) {
  return source
    .replace(/\/\*[\s\S]*?\*\//g, '')
    .replace(/\/\/.*$/gm, '');
}

function checkBalancedDelimiters(source, label) {
  const clean = stripComments(source);
  const stack = [];
  const pairs = { ')': '(', '}': '{', ']': '[' };
  for (let i = 0; i < clean.length; i++) {
    const ch = clean[i];
    if (ch === '(' || ch === '{' || ch === '[') {
      stack.push(ch);
    } else if (pairs[ch]) {
      if (stack.pop() !== pairs[ch]) {
        throw new Error(`${label}: Unbalanced delimiter "${ch}"`);
      }
    }
  }
  if (stack.length > 0) {
    throw new Error(`${label}: Unclosed delimiter "${stack[stack.length - 1]}"`);
  }
}

function extractDeclaredUniforms(source) {
  const clean = stripComments(source);
  const map = new Map();
  const re = /\buniform\s+(\w+)\s+(\w+)\s*;/g;
  let m;
  while ((m = re.exec(clean)) !== null) {
    map.set(m[2], m[1]);
  }
  return map;
}

function hasCommand(cmd, args = ['--version']) {
  const probe = spawnSync(cmd, args, { encoding: 'utf8' });
  return probe.status === 0;
}

function compileWithGlslang(source, stage, label) {
  const result = spawnSync('glslangValidator', ['--stdin', '-S', stage], {
    input: source,
    encoding: 'utf8',
  });
  if (result.status !== 0) {
    throw new Error(
      `glslangValidator failed for ${label} (${stage}):\n${result.stdout}\n${result.stderr}`
    );
  }
}

function validateWgslFile(source, relPath, useNaga) {
  checkBalancedDelimiters(source, relPath);
  if (!/@fragment\b/.test(source)) {
    throw new Error(`${relPath}: missing @fragment entry point`);
  }
  if (!/\bfn\s+\w+\s*\(/.test(source)) {
    throw new Error(`${relPath}: missing WGSL fn declaration`);
  }
  if (useNaga) {
    const fullPath = path.join(SHADERS_DIR, relPath);
    const result = spawnSync('naga', [fullPath], { encoding: 'utf8' });
    if (result.status !== 0) {
      throw new Error(`naga failed for ${relPath}:\n${result.stdout}\n${result.stderr}`);
    }
  }
}

async function main() {
  const useGlslang = hasCommand('glslangValidator');
  const useNaga = hasCommand('naga');
  let validatedCount = 0;

  console.log(
    `Validating shaders (${MATERIAL_CATALOG.length} materials + pipeline + WGSL) | glslangValidator: ${
      useGlslang ? 'ENABLED' : 'local structural'
    } | naga: ${useNaga ? 'ENABLED' : 'local structural'}`
  );

  // 1. Validate shared vertex shader
  const vertSource = await composeShaderSource('common/vertex.glsl', loadShaderFile);
  if (!vertSource.startsWith('#version 300 es')) {
    throw new Error('common/vertex.glsl must start with #version 300 es');
  }
  checkBalancedDelimiters(vertSource, 'common/vertex.glsl');
  if (useGlslang) compileWithGlslang(vertSource, 'vert', 'common/vertex.glsl');
  validatedCount += 1;
  console.log('  [PASS] common/vertex.glsl');

  // 2. Validate post-processing shaders
  const postVert = await composeShaderSource('post/fullscreen_vert.glsl', loadShaderFile);
  if (!postVert.startsWith('#version 300 es')) {
    throw new Error('post/fullscreen_vert.glsl must start with #version 300 es');
  }
  checkBalancedDelimiters(postVert, 'post/fullscreen_vert.glsl');
  if (useGlslang) compileWithGlslang(postVert, 'vert', 'post/fullscreen_vert.glsl');
  validatedCount += 1;
  console.log('  [PASS] post/fullscreen_vert.glsl');

  const postFrag = await composeShaderSource('post/stylized_post.glsl', loadShaderFile);
  if (!postFrag.startsWith('#version 300 es')) {
    throw new Error('post/stylized_post.glsl must start with #version 300 es');
  }
  checkBalancedDelimiters(postFrag, 'post/stylized_post.glsl');
  if (useGlslang) compileWithGlslang(postFrag, 'frag', 'post/stylized_post.glsl');
  validatedCount += 1;
  console.log('  [PASS] post/stylized_post.glsl');

  // 3. Validate each catalog material shader (+ WGSL mirror if present)
  const seenIds = new Set();
  for (const mat of MATERIAL_CATALOG) {
    if (seenIds.has(mat.id)) {
      throw new Error(`Duplicate material id: ${mat.id}`);
    }
    seenIds.add(mat.id);

    const fragSource = await composeShaderSource(mat.shaderPath, loadShaderFile);
    if (!fragSource.startsWith('#version 300 es')) {
      throw new Error(`${mat.shaderPath}: must start with #version 300 es`);
    }
    if (!/\bprecision\s+highp\s+float\s*;/.test(fragSource)) {
      throw new Error(`${mat.shaderPath}: missing "precision highp float;"`);
    }
    if (!/\bvoid\s+main\s*\(\s*\)/.test(fragSource)) {
      throw new Error(`${mat.shaderPath}: missing void main()`);
    }
    if (!/\bout\s+vec4\s+fragColor\s*;/.test(fragSource)) {
      throw new Error(`${mat.shaderPath}: missing "out vec4 fragColor;"`);
    }

    checkBalancedDelimiters(fragSource, mat.shaderPath);

    const declared = extractDeclaredUniforms(fragSource);
    for (const std of ['uTime', 'uCameraPos', 'uLightDir']) {
      if (!declared.has(std)) {
        throw new Error(`${mat.shaderPath}: missing required standard uniform "${std}"`);
      }
    }

    for (const u of mat.uniforms) {
      const expectedType = u.type === 'color' ? 'vec3' : 'float';
      const actualType = declared.get(u.name);
      if (!actualType) {
        throw new Error(`${mat.shaderPath}: catalog uniform "${u.name}" is not declared in GLSL`);
      }
      if (actualType !== expectedType) {
        throw new Error(
          `${mat.shaderPath}: uniform "${u.name}" type mismatch (catalog=${expectedType}, glsl=${actualType})`
        );
      }
      if (u.type === 'float') {
        if (typeof u.min !== 'number' || typeof u.max !== 'number' || u.min >= u.max) {
          throw new Error(`${mat.id}: float uniform "${u.name}" has invalid min/max bounds`);
        }
        if (typeof u.step !== 'number' || u.step <= 0) {
          throw new Error(`${mat.id}: float uniform "${u.name}" must have step > 0`);
        }
        if (typeof u.value !== 'number' || u.value < u.min || u.value > u.max) {
          throw new Error(`${mat.id}: float uniform "${u.name}" default value (${u.value}) out of [${u.min}, ${u.max}]`);
        }
      } else if (u.type === 'color') {
        if (typeof u.value !== 'string' || !/^#[0-9a-fA-F]{6}$/.test(u.value)) {
          throw new Error(`${mat.id}: color uniform "${u.name}" must be #RRGGBB hex (got "${u.value}")`);
        }
      }
    }

    if (useGlslang) {
      compileWithGlslang(fragSource, 'frag', mat.shaderPath);
    }
    validatedCount += 1;
    console.log(`  [PASS] ${mat.id} (${mat.shaderPath}) — ${mat.uniforms.length} uniforms verified`);

    if (!mat.wgslPath) {
      throw new Error(`${mat.id}: missing required wgslPath (100% GLSL/WGSL parity enforced)`);
    }
    const wgslSource = await loadShaderFile(mat.wgslPath);
    validateWgslFile(wgslSource, mat.wgslPath, useNaga);
    validatedCount += 1;
    console.log(`  [PASS] ${mat.id} WGSL mirror (${mat.wgslPath})`);

    const stage = getStagePresetForMaterial(mat.id);
    const gdSource = exportGodot4Shader({
      material: mat,
      composedGlsl: fragSource,
      activeUniforms: mat.uniforms,
      lightDir: [0.45, 0.75, 0.48],
      displacement: { mode: stage.displaceMode, amplitude: stage.displaceAmp },
      geometry: stage.geometry,
    });
    checkBalancedDelimiters(gdSource, `${mat.id}.gdshader`);
    if (!gdSource.includes('shader_type spatial;') || !gdSource.includes('void vertex()') || !gdSource.includes('void fragment()') || !gdSource.includes('ALBEDO =')) {
      throw new Error(`${mat.id}.gdshader: invalid Godot 4 spatial shader structure`);
    }
    for (const forbidden of ['#version', 'precision highp', 'fragColor', 'uTime', 'uCameraPos', 'vUv']) {
      if (gdSource.includes(forbidden)) {
        throw new Error(`${mat.id}.gdshader: unconverted GLSL token "${forbidden}"`);
      }
    }
    validatedCount += 1;
  }

  console.log(`\nAll ${validatedCount} shaders (GLSL + WGSL + Godot 4 export) passed validation.`);
}

main().catch((err) => {
  console.error(`\n[SHADER VALIDATION FAILED]\n${err.message}`);
  process.exit(1);
});
