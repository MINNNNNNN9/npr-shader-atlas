#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uInkThickness;
uniform float uDryBrushJitter;
uniform float uWashContrast;
uniform float uPaperFiber;
uniform vec3 uInkColor;
uniform vec3 uPaperColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"
#include "lighting/ink_edge.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);

  float ndotl = dot(N, normalize(uLightDir)) * 0.5 + 0.5;
  float washNoise = domainWarpFbm(vUv * 4.5, 0.9);
  float inkWash = 1.0 - smoothstep(0.22, 0.78, ndotl * 0.78 + washNoise * 0.34);
  inkWash = pow(clamp(inkWash, 0.0, 1.0), uWashContrast);

  float edge = inkEdgeFactor(N, V, vUv, uInkThickness, uDryBrushJitter);
  // Dry-brush "飛白" breakups inside silhouette stroke
  float dryBreak = smoothstep(0.32, 0.72, perlin2D(vUv * 42.0));
  float stroke = clamp(edge * mix(1.0, dryBreak, uDryBrushJitter * 0.75), 0.0, 1.0);

  // Xuan paper fiber texture
  float fibers = fbmPerlin(vec2(vUv.x * 28.0, vUv.y * 8.0), 4) * 0.5 + perlin2D(vUv * 64.0) * 0.5;
  vec3 paper = uPaperColor * (1.0 - (1.0 - fibers) * uPaperFiber * 0.18);

  vec3 washed = mix(paper, mix(paper, uInkColor, 0.78), inkWash);
  vec3 finalColor = mix(washed, uInkColor, stroke);

  fragColor = vec4(finalColor, 1.0);
}
