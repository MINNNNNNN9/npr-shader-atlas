#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uCordDensity;
uniform float uBandCount;
uniform float uKilnSoot;
uniform float uCelBands;
uniform vec3 uClayColor;
uniform vec3 uOchreAccent;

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

  // Diagonal cord-marked impressions (繩紋陶) + horizontal incised chevron bands
  float diagA = sin((vUv.x * 0.8 + vUv.y * 1.2) * uCordDensity * 6.28318);
  float diagB = sin((vUv.x * 1.1 - vUv.y * 0.7) * uCordDensity * 4.5);
  float cordTexture = smoothstep(-0.2, 0.6, diagA * 0.65 + diagB * 0.35);

  float bandY = fract(vUv.y * uBandCount);
  float zigzag = abs(fract(vUv.x * uBandCount * 2.0) * 2.0 - 1.0);
  float chevronBand = smoothstep(0.12, 0.22, bandY) * (1.0 - smoothstep(0.32, 0.42, bandY));
  float incisedLine = (1.0 - smoothstep(0.05, 0.14, abs(bandY - (0.22 + zigzag * 0.1)))) * chevronBand;

  float handPinch = fbmPerlin(vUv * 6.0, 4);
  float sootMask = smoothstep(0.45, 0.88, fbmPerlin(vUv * 3.2 + vec2(2.4, 7.1), 4)) * uKilnSoot;

  vec3 clay = mix(uClayColor * 0.84, uClayColor * 1.08, cordTexture * 0.55 + handPinch * 0.45);
  clay = mix(clay, uOchreAccent, chevronBand * 0.65);
  clay = mix(clay, uClayColor * 0.45, incisedLine * 0.85);
  clay = mix(clay, vec3(0.14, 0.12, 0.11), sootMask * 0.72);

  vec3 perturbedN = normalize(N + vec3((cordTexture - 0.5) * 0.18, (incisedLine * -0.35), (handPinch - 0.5) * 0.15));
  vec3 lit = applyCelLighting(
    clay,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.22,
    vec3(0.48, 0.36, 0.32),
    vec3(0.98, 0.82, 0.66)
  );

  fragColor = vec4(lit, 1.0);
}
