#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uWashScale;
uniform float uEdgePooling;
uniform float uPaperTooth;
uniform float uCelBands;
uniform vec3 uWarmWashColor;
uniform vec3 uCoolWashColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/fbm.glsl"
#include "lighting/cel_lighting.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Cold-press cotton paper tooth grain (水彩紙肌理)
  float fineGrain = hash12(floor(vUv * 260.0));
  float tooth = fbmPerlin(vUv * 26.0, 3) * 0.65 + fineGrain * 0.35;
  vec3 paperBase = vec3(0.95, 0.92, 0.85) * (1.0 - (1.0 - tooth) * 0.14 * uPaperTooth);

  // Two-layer domain-warped pigment blooms (水彩暈染與顏料擴散)
  float washA = domainWarpFbm(vUv * uWashScale + vec2(0.0, uTime * 0.02), 1.25);
  float washB = domainWarpFbm(vUv * uWashScale * 1.35 + vec2(4.7, 2.3), 0.95);

  // Soft cel lighting drives warm/cool watercolor wash separation
  float ndotl = dot(N, L) * 0.5 + 0.5;
  float warpedLight = clamp(ndotl + (washA - 0.5) * 0.38, 0.0, 1.0);
  float bandPos = warpedLight * uCelBands;
  float bandFrac = fract(bandPos);
  float stepped = floor(bandPos) / max(uCelBands - 1.0, 1.0);

  // Wet-edge pigment pooling ("backrun" dark rings along wash boundaries)
  float lightEdge = exp(-pow((bandFrac - 0.08) * 9.5, 2.0));
  float bloomEdge = 1.0 - smoothstep(0.02, 0.11, abs(washB - 0.5));
  float pooling = clamp((lightEdge * 0.72 + bloomEdge * 0.58) * uEdgePooling, 0.0, 1.0);

  // Pigment granulation settles into paper valleys
  float granulation = mix(1.0, 0.78 + 0.38 * tooth, uPaperTooth);
  vec3 pigment = mix(uCoolWashColor, uWarmWashColor, smoothstep(0.18, 0.86, stepped + (washB - 0.5) * 0.25));
  vec3 pooledPigment = pigment * vec3(0.62, 0.58, 0.68);
  vec3 washColor = mix(pigment, pooledPigment, pooling);

  // Translucent watercolor glaze composited over cold-press paper
  float washDensity = clamp(0.45 + 0.42 * washA + 0.22 * pooling, 0.0, 0.95) * granulation;
  vec3 color = mix(paperBase, washColor * paperBase * 1.08, washDensity);

  // Soft paper-white grazing rim to preserve hand-painted lightness
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  color = mix(color, paperBase, smoothstep(0.55, 0.92, fresnel) * 0.28);

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
