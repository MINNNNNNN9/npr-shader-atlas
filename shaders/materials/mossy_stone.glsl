#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uMossCoverage;
uniform float uMossScale;
uniform float uFuzzyRim;
uniform float uCelBands;
uniform vec3 uMossColor;
uniform vec3 uStoneColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"
#include "lighting/cel_lighting.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);

  float upMask = clamp(N.y * 0.5 + 0.5, 0.0, 1.0);
  float patchNoise = fbmPerlin(vUv * uMossScale, 5);
  float microTuft = simplex2D(vUv * uMossScale * 7.5);
  float mossMask = smoothstep(1.0 - uMossCoverage, 1.0 - uMossCoverage + 0.18, upMask * 0.65 + patchNoise * 0.55);

  vec3 stonePattern = uStoneColor * (0.85 + ridgedFbm(vUv * 7.0, 4) * 0.25);
  vec3 mossPattern = mix(uMossColor * 0.72, uMossColor * 1.18, microTuft);
  vec3 albedo = mix(stonePattern, mossPattern, mossMask);

  vec3 perturbedN = normalize(N + vec3(microTuft - 0.5, patchNoise - 0.5, microTuft - 0.5) * mix(0.12, 0.28, mossMask));
  vec3 lit = applyCelLighting(
    albedo,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    uFuzzyRim * mossMask,
    vec3(0.42, 0.54, 0.48),
    vec3(0.76, 0.94, 0.52)
  );

  fragColor = vec4(lit, 1.0);
}
