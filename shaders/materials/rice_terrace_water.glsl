#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uTerraceSteps;
uniform float uBundWidth;
uniform float uRippleAmount;
uniform float uCelBands;
uniform vec3 uPaddySkyColor;
uniform vec3 uBundGrassColor;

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

  // Curved hillside contour field forming stepped rice terraces (梯田等高線階梯)
  float hillSlope = vUv.y + (fbmPerlin(vUv * 2.6, 3) - 0.5) * 0.34;
  float terracePhase = hillSlope * uTerraceSteps;
  float terraceFrac = fract(terracePhase);
  float terraceId = floor(terracePhase);

  // Raised grassy earthen bund along each terrace edge (田埂草坡)
  float bundMask = 1.0 - smoothstep(uBundWidth * 0.6, uBundWidth, min(terraceFrac, 1.0 - terraceFrac));

  // Gentle breeze ripples over flooded mirror-like paddy water
  float breeze = sin(vUv.x * 28.0 + uTime * 1.4 + fbmPerlin(vUv * 9.0, 3) * 4.0) * 0.5 + 0.5;
  float cellTint = hash12(vec2(terraceId, 7.3));

  // Sky reflection blended with subtle paddy depth and young rice sprouts
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.4);
  vec3 waterDeep = mix(uPaddySkyColor * 0.58, uPaddySkyColor * 1.08, 0.35 + 0.55 * fresnel + cellTint * 0.14);
  waterDeep += vec3(0.12, 0.16, 0.18) * breeze * uRippleAmount;

  float grassDetail = fbmPerlin(vUv * 24.0, 3);
  vec3 bundAlbedo = mix(uBundGrassColor * 0.72, uBundGrassColor * 1.24, grassDetail);

  vec3 albedo = mix(waterDeep, bundAlbedo, bundMask);
  vec3 perturbedN = normalize(N + vec3((breeze - 0.5) * 0.14 * uRippleAmount * (1.0 - bundMask), bundMask * 0.16, 0.0));

  vec3 lit = applyCelLighting(
    albedo,
    perturbedN,
    L,
    V,
    uCelBands,
    0.26,
    vec3(0.36, 0.42, 0.48),
    vec3(0.95, 0.96, 0.88)
  );

  // Mirror sun glint on water terraces
  vec3 H = normalize(L + V);
  float sunGlint = pow(max(dot(perturbedN, H), 0.0), 42.0) * (1.0 - bundMask);
  lit += vec3(1.0, 0.96, 0.84) * sunGlint * 0.65;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
