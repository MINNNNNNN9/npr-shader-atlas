#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uPoreScale;
uniform float uErosionDepth;
uniform float uBleachAmount;
uniform float uCelBands;
uniform vec3 uLimestoneColor;
uniform vec3 uCavityColor;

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

  // Multi-scale coral reef pores (large karst pits + fine skeletal alveoli)
  vec3 macroPore = worley2D(vUv * uPoreScale, 0.95);
  vec3 microPore = worley2D(vUv * uPoreScale * 3.4 + vec2(4.2, 1.7), 0.9);
  float cavity = smoothstep(0.34, 0.12, macroPore.x) * 0.72 + smoothstep(0.28, 0.09, microPore.x) * 0.45;
  cavity = clamp(cavity * uErosionDepth, 0.0, 1.0);

  float weatheredBand = fbmPerlin(vUv * 5.0, 4);
  float sunBleach = smoothstep(0.35, 0.85, clamp(N.y * 0.5 + 0.5, 0.0, 1.0) * 0.65 + weatheredBand * 0.45) * uBleachAmount;

  vec3 rock = mix(uLimestoneColor, vec3(0.92, 0.89, 0.82), sunBleach * 0.7);
  rock = mix(rock, uCavityColor, cavity * 0.85);

  vec3 perturbedN = normalize(N + vec3((macroPore.x - 0.5) * 0.3, (microPore.x - 0.5) * 0.25, -cavity * 0.35));
  vec3 lit = applyCelLighting(
    rock,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.26,
    vec3(0.55, 0.50, 0.48),
    vec3(0.98, 0.93, 0.82)
  );

  fragColor = vec4(lit, 1.0);
}
