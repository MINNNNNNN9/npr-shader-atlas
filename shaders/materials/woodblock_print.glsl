#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uHatchDensity;
uniform float uLineThickness;
uniform float uCarveRoughness;
uniform float uEdgeWeight;
uniform vec3 uInkColor;
uniform vec3 uPaperColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"
#include "lighting/ink_edge.glsl"
#include "lighting/hatching.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  float ndotl = dot(N, L) * 0.5 + 0.5;
  float woodCarve = (fbmPerlin(vec2(vUv.x * 10.0, vUv.y * 28.0), 3) - 0.5) * uCarveRoughness;
  vec2 carvedUv = vUv + vec2(woodCarve * 0.035, woodCarve * 0.015);

  float hatch = crossHatchShadow(carvedUv, ndotl + woodCarve * 0.25, uHatchDensity, uLineThickness);
  float rimInk = inkEdgeFactor(N, V, vUv, uEdgeWeight, 0.14);

  float inkMask = clamp((1.0 - hatch) + rimInk, 0.0, 1.0);
  // Subtle woodblock paper tooth
  float tooth = perlin2D(vUv * 48.0) * 0.08;
  vec3 paper = uPaperColor * (0.96 + tooth);

  vec3 finalColor = mix(paper, uInkColor, inkMask);
  fragColor = vec4(finalColor, 1.0);
}
