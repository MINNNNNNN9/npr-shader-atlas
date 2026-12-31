#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uSwirlScale;
uniform float uIridescence;
uniform float uRingDensity;
uniform float uCelBands;
uniform vec3 uPearlBase;
uniform vec3 uRimAccent;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"
#include "lighting/cel_lighting.glsl"

out vec4 fragColor;

// Cosine spectral iridescence palette (thin-film interference approximation)
vec3 spectralPalette(float t) {
  vec3 a = vec3(0.55, 0.58, 0.62);
  vec3 b = vec3(0.42, 0.38, 0.45);
  vec3 c = vec3(1.0, 1.0, 1.0);
  vec3 d = vec3(0.10, 0.38, 0.68);
  return a + b * cos(6.28318 * (c * t + d));
}

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);

  float flow = domainWarpFbm(vUv * uSwirlScale, 1.1);
  float growthRings = sin((vUv.y * uRingDensity + flow * 1.8) * 6.28318) * 0.5 + 0.5;
  float ndotv = clamp(dot(N, V), 0.0, 1.0);

  vec3 irid = spectralPalette(ndotv * 1.15 + flow * 0.85 + growthRings * 0.18);
  vec3 nacre = mix(uPearlBase, irid, uIridescence);
  nacre *= 0.9 + growthRings * 0.16;

  vec3 perturbedN = normalize(N + vec3((flow - 0.5) * 0.22, (growthRings - 0.5) * 0.16, 0.0));
  vec3 lit = applyCelLighting(
    nacre,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.58,
    vec3(0.44, 0.52, 0.64),
    uRimAccent
  );

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
