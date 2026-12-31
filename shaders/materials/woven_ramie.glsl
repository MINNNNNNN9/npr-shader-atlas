#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uWeaveDensity;
uniform float uMotifScale;
uniform float uFabricSheen;
uniform float uCelBands;
uniform vec3 uRamieColor;
uniform vec3 uDyeAccent;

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

  // Plain-weave warp & weft thread interlocking
  float warp = sin(vUv.x * uWeaveDensity * 6.28318);
  float weft = sin(vUv.y * uWeaveDensity * 6.28318);
  float checker = sign(sin(vUv.x * uWeaveDensity * 3.14159) * sin(vUv.y * uWeaveDensity * 3.14159));
  float threadHeight = mix(warp * 0.5 + 0.5, weft * 0.5 + 0.5, step(0.0, checker));

  // Traditional diamond motif band (菱紋)
  vec2 mUv = fract(vec2(vUv.x * uMotifScale, vUv.y * uMotifScale)) - 0.5;
  float diamond = abs(mUv.x) + abs(mUv.y);
  float motifRing = smoothstep(0.36, 0.32, diamond) - smoothstep(0.24, 0.20, diamond);
  float motifCenter = smoothstep(0.12, 0.08, diamond);
  float stripeMask = smoothstep(0.22, 0.26, fract(vUv.y * 2.0)) * (1.0 - smoothstep(0.74, 0.78, fract(vUv.y * 2.0)));
  float dyeMask = clamp((motifRing + motifCenter) * stripeMask, 0.0, 1.0);

  float fiberNoise = perlin2D(vUv * 42.0);
  vec3 baseFabric = mix(uRamieColor * 0.86, uRamieColor * 1.12, threadHeight * 0.7 + fiberNoise * 0.3);
  vec3 albedo = mix(baseFabric, uDyeAccent * (0.85 + threadHeight * 0.25), dyeMask * 0.92);

  vec3 perturbedN = normalize(N + vec3((warp * 0.14), (weft * 0.14), 0.0));
  vec3 lit = applyCelLighting(
    albedo,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    uFabricSheen,
    vec3(0.52, 0.46, 0.42),
    vec3(0.98, 0.92, 0.84)
  );

  fragColor = vec4(lit, 1.0);
}
