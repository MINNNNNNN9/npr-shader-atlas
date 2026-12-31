// Godot 4 Spatial Shader (.gdshader) Exporter
// Converts any composed GLSL 300 es material + current live Uniform values + active Vertex Motion
// into a ready-to-use Godot 4.x ShaderMaterial file.

import { hexToRgbNormalized } from './mat4.js';
import { DISPLACE_MODE_LABELS } from './stagePresets.js';

const DOUBLE_SIDED_GEOS = new Set([
  'plane',
  'terrain',
  'pottery',
  'shell',
  'ocean',
  'terrace',
  'foliage',
  'trunk',
  'basalt',
  'crystal',
]);

function formatFloat(val, digits = 3) {
  const n = Number(val);
  if (!Number.isFinite(n)) return '0.0';
  const s = n.toFixed(digits).replace(/\.?0+$/, '');
  return s.includes('.') ? s : `${s}.0`;
}

function buildVertexSection(mode, amplitude) {
  const m = Number(mode) || 0;
  const amp = Number(amplitude) || 0;

  if (m === 1 && amp > 0.001) {
    return `void add_gerstner_wave(
  vec2 posXZ,
  vec2 dir,
  float freq,
  float amp,
  float steepness,
  float speed,
  inout vec3 disp,
  inout vec3 tangent,
  inout vec3 bitangent
) {
  vec2 d = normalize(dir);
  float phase = dot(d, posXZ) * freq + TIME * speed;
  float c = cos(phase);
  float s = sin(phase);
  float qa = steepness * amp;

  disp.x += d.x * qa * c;
  disp.y += amp * s;
  disp.z += d.y * qa * c;

  float wa = freq * amp;
  float qwa = steepness * wa;
  tangent += vec3(-d.x * d.x * qwa * s, d.x * wa * c, -d.x * d.y * qwa * s);
  bitangent += vec3(-d.x * d.y * qwa * s, d.y * wa * c, -d.y * d.y * qwa * s);
}

void vertex() {
  vec3 pos = VERTEX;
  vec3 norm = normalize(NORMAL);

  if (uDisplaceAmp > 0.001) {
    vec3 disp = vec3(0.0);
    vec3 T = vec3(1.0, 0.0, 0.0);
    vec3 B = vec3(0.0, 0.0, 1.0);
    float a = uDisplaceAmp;

    add_gerstner_wave(pos.xz, vec2(1.0, 0.35), 2.35, 0.135 * a, 0.52, 1.65, disp, T, B);
    add_gerstner_wave(pos.xz, vec2(0.42, -0.91), 3.60, 0.080 * a, 0.44, 2.10, disp, T, B);
    add_gerstner_wave(pos.xz, vec2(-0.78, 0.62), 6.10, 0.036 * a, 0.34, 2.85, disp, T, B);
    add_gerstner_wave(pos.xz, vec2(0.24, 0.97), 10.40, 0.016 * a, 0.24, 3.60, disp, T, B);

    if (abs(norm.y) > 0.7) {
      pos += disp;
      norm = normalize(cross(B, T));
    } else {
      pos += norm * (disp.y * 0.55);
    }
  }

  VERTEX = pos;
  NORMAL = norm;
  vLocalPos = pos;
  vWorldPos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
  vNormal = normalize(MODEL_NORMAL_MATRIX * norm);
}`;
  }

  if (m === 2 && amp > 0.001) {
    return `void add_ripple_wave(
  vec2 posXZ,
  vec2 dir,
  float freq,
  float amp,
  float steepness,
  float speed,
  inout vec3 disp,
  inout vec3 tangent,
  inout vec3 bitangent
) {
  vec2 d = normalize(dir);
  float phase = dot(d, posXZ) * freq + TIME * speed;
  float c = cos(phase);
  float s = sin(phase);
  float qa = steepness * amp;

  disp.x += d.x * qa * c;
  disp.y += amp * s;
  disp.z += d.y * qa * c;

  float wa = freq * amp;
  float qwa = steepness * wa;
  tangent += vec3(-d.x * d.x * qwa * s, d.x * wa * c, -d.x * d.y * qwa * s);
  bitangent += vec3(-d.x * d.y * qwa * s, d.y * wa * c, -d.y * d.y * qwa * s);
}

void vertex() {
  vec3 pos = VERTEX;
  vec3 norm = normalize(NORMAL);

  if (uDisplaceAmp > 0.001) {
    vec3 disp = vec3(0.0);
    vec3 T = vec3(1.0, 0.0, 0.0);
    vec3 B = vec3(0.0, 0.0, 1.0);
    float a = uDisplaceAmp;

    add_ripple_wave(pos.xz, vec2(0.85, 0.52), 4.2, 0.036 * a, 0.18, 1.45, disp, T, B);
    add_ripple_wave(pos.xz, vec2(-0.60, 0.80), 6.8, 0.020 * a, 0.16, 1.95, disp, T, B);
    add_ripple_wave(pos.xz, vec2(0.30, -0.95), 9.5, 0.011 * a, 0.10, 2.50, disp, T, B);

    float flatWaterMask = smoothstep(0.82, 0.96, norm.y);
    if (flatWaterMask > 0.01) {
      pos += disp * flatWaterMask;
      norm = normalize(mix(norm, normalize(cross(B, T)), 0.70 * flatWaterMask));
    } else if (abs(norm.y) <= 0.55) {
      pos += norm * (disp.y * 0.35);
    }
  }

  VERTEX = pos;
  NORMAL = norm;
  vLocalPos = pos;
  vWorldPos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
  vNormal = normalize(MODEL_NORMAL_MATRIX * norm);
}`;
  }

  if (m === 3 && amp > 0.001) {
    return `void vertex() {
  vec3 pos = VERTEX;
  vec3 norm = normalize(NORMAL);

  if (uDisplaceAmp > 0.001) {
    float a = uDisplaceAmp;
    if (abs(norm.z) > 0.7) {
      float pin = smoothstep(1.0, 0.12, UV.y);
      float w1 = sin(pos.x * 3.2 - TIME * 2.3 + pos.y * 1.1);
      float w2 = sin(pos.x * 6.4 - TIME * 3.6 - pos.y * 2.2) * 0.35;
      float dz = (w1 + w2) * 0.13 * a * pin;
      float dZdx = (cos(pos.x * 3.2 - TIME * 2.3 + pos.y * 1.1) * 3.2 +
                    cos(pos.x * 6.4 - TIME * 3.6 - pos.y * 2.2) * 2.24) * 0.13 * a * pin;
      float dZdy = (cos(pos.x * 3.2 - TIME * 2.3 + pos.y * 1.1) * 1.1 -
                    cos(pos.x * 6.4 - TIME * 3.6 - pos.y * 2.2) * 0.77) * 0.13 * a * pin;
      pos.z += dz;
      norm = normalize(vec3(-dZdx, -dZdy, 1.0));
    } else {
      pos.x += sin(TIME * 1.9 + pos.y * 2.2) * 0.09 * a;
    }
  }

  VERTEX = pos;
  NORMAL = norm;
  vLocalPos = pos;
  vWorldPos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
  vNormal = normalize(MODEL_NORMAL_MATRIX * norm);
}`;
  }

  if (m === 4 && amp > 0.001) {
    return `void vertex() {
  vec3 pos = VERTEX;
  vec3 norm = normalize(NORMAL);

  if (uDisplaceAmp > 0.001) {
    float a = uDisplaceAmp;
    float heightFactor = pow(clamp((pos.y + 0.95) / 1.9, 0.0, 1.0), 1.65);
    float phase = pos.x * 2.1 + pos.z * 1.7;
    float gust = sin(TIME * 1.85 + phase) + 0.42 * sin(TIME * 3.35 - phase * 1.4);
    float crossGust = cos(TIME * 1.45 + phase * 0.85) * 0.45;
    pos.x += gust * 0.16 * a * heightFactor;
    pos.z += crossGust * 0.11 * a * heightFactor;
    pos.y -= abs(gust) * 0.04 * a * heightFactor;
  }

  VERTEX = pos;
  NORMAL = norm;
  vLocalPos = pos;
  vWorldPos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
  vNormal = normalize(MODEL_NORMAL_MATRIX * norm);
}`;
  }

  if (m === 5 && amp > 0.001) {
    return `void vertex() {
  vec3 pos = VERTEX;
  vec3 norm = normalize(NORMAL);

  if (uDisplaceAmp > 0.001) {
    float a = uDisplaceAmp;
    float r1 = sin(pos.x * 4.5 + pos.z * 3.8) * cos(pos.y * 4.2 - pos.z * 3.1);
    float r2 = sin(pos.x * 9.2 - pos.z * 8.4 + pos.y * 6.0) * 0.35;
    pos += norm * ((r1 + r2) * 0.068 * a);
  }

  VERTEX = pos;
  NORMAL = norm;
  vLocalPos = pos;
  vWorldPos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
  vNormal = normalize(MODEL_NORMAL_MATRIX * norm);
}`;
  }

  return `void vertex() {
  vLocalPos = VERTEX;
  vWorldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
  vNormal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}`;
}

function convertGlslBodyToGodot(composedGlsl) {
  let body = composedGlsl
    .replace(/^\s*#version\s+300\s+es\s*$/gm, '')
    .replace(/^\s*precision\s+\w+\s+float\s*;\s*$/gm, '')
    .replace(/^\s*in\s+vec[234]\s+v\w+\s*;\s*$/gm, '')
    .replace(/^\s*out\s+vec4\s+fragColor\s*;\s*$/gm, '')
    .replace(/^\s*uniform\s+\w+\s+\w+\s*;\s*$/gm, '');

  // Godot 4 requires mat2(vec2(...), vec2(...)) instead of 4-scalar mat2(a, b, c, d)
  body = body.replace(
    /\bmat2\(\s*([^,()]+?)\s*,\s*([^,()]+?)\s*,\s*([^,()]+?)\s*,\s*([^,()]+?)\s*\)/g,
    'mat2(vec2($1, $2), vec2($3, $4))'
  );

  // Convert standard WebGL2 built-ins & entry point to Godot 4 Spatial Shading Language
  body = body
    .replace(/\bvoid\s+main\s*\(\s*\)/g, 'void fragment()')
    .replace(/\buTime\b/g, 'TIME')
    .replace(/\buCameraPos\b/g, 'CAMERA_POSITION_WORLD')
    .replace(/\bvUv\b/g, 'UV')
    .replace(/fragColor\s*=\s*vec4\((.+),\s*1\.0\s*\)\s*;/g, 'ALBEDO = $1;')
    .replace(/fragColor\s*=\s*([^;]+);/g, 'ALBEDO = ($1).rgb;');

  return body.replace(/\n{3,}/g, '\n\n').trim();
}

export function exportGodot4Shader({
  material,
  composedGlsl,
  activeUniforms,
  lightDir,
  displacement,
  geometry,
}) {
  const dispMode = Number(displacement?.mode || 0);
  const dispAmp = Number(displacement?.amplitude || 0);
  const hasVertexMotion = dispMode > 0 && dispAmp > 0.001;
  const doubleSided = DOUBLE_SIDED_GEOS.has(geometry);
  const renderModes = doubleSided ? 'unshaded, cull_disabled' : 'unshaded';

  const lx = formatFloat(lightDir?.[0] ?? 0.45);
  const ly = formatFloat(lightDir?.[1] ?? 0.75);
  const lz = formatFloat(lightDir?.[2] ?? 0.48);

  const uniformLines = [
    `uniform vec3 uLightDir = vec3(${lx}, ${ly}, ${lz});`,
  ];

  if (hasVertexMotion) {
    uniformLines.push(
      `uniform float uDisplaceAmp : hint_range(0.0, 2.0, 0.05) = ${formatFloat(dispAmp, 2)};`
    );
  }

  for (const u of activeUniforms) {
    if (u.type === 'float') {
      uniformLines.push(
        `uniform float ${u.name} : hint_range(${formatFloat(u.min, 3)}, ${formatFloat(u.max, 3)}, ${formatFloat(u.step, 3)}) = ${formatFloat(u.value, 3)};`
      );
    } else if (u.type === 'color') {
      const [r, g, b] = hexToRgbNormalized(u.value);
      uniformLines.push(
        `uniform vec3 ${u.name} : source_color = vec3(${formatFloat(r, 3)}, ${formatFloat(g, 3)}, ${formatFloat(b, 3)});`
      );
    }
  }

  const modeLabel = DISPLACE_MODE_LABELS[dispMode] || '靜態模型';
  const vertexSection = buildVertexSection(dispMode, dispAmp);
  const fragmentBody = convertGlslBodyToGodot(composedGlsl);

  return `// Exported from npr-shader-atlas — Godot 4.x Spatial Shader (.gdshader)
// Material: ${material.name} (${material.enName}) [${material.id}]
// Vertex Motion: ${modeLabel}${hasVertexMotion ? ` (amp=${formatFloat(dispAmp, 2)})` : ''}
// Note: Uses "unshaded" to match the WebGL2 studio lighting 1:1.
//       To match studio colors closely, set WorldEnvironment Tonemapper to Linear.

shader_type spatial;
render_mode ${renderModes};

${uniformLines.join('\n')}

varying vec3 vWorldPos;
varying vec3 vNormal;
varying vec3 vLocalPos;

${vertexSection}

${fragmentBody}
`;
}
