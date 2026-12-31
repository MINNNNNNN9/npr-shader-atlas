#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uRingFrequency;
uniform float uWarpStrength;
uniform float uGrooveDepth;
uniform float uCelBands;
uniform vec3 uHeartwoodColor;
uniform vec3 uSapwoodColor;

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

  vec2 fiberUv = vec2(vUv.x * 3.0, vUv.y * 14.0);
  float warp = domainWarpFbm(fiberUv * 0.55, uWarpStrength);
  float rings = fract((vUv.x * uRingFrequency) + warp * 3.2);
  float ringBand = smoothstep(0.08, 0.25, rings) * (1.0 - smoothstep(0.75, 0.94, rings));

  float barkGroove = ridgedFbm(vec2(vUv.x * 16.0 + warp * 2.0, vUv.y * 3.5), 4);
  vec3 wood = mix(uHeartwoodColor, uSapwoodColor, ringBand);
  wood *= 1.0 - barkGroove * uGrooveDepth * 0.35;

  vec3 perturbedN = normalize(N + vec3((ringBand - 0.5) * 0.2, (barkGroove - 0.5) * uGrooveDepth * 0.3, 0.0));
  vec3 lit = applyCelLighting(
    wood,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.25,
    vec3(0.46, 0.38, 0.34),
    vec3(0.94, 0.84, 0.72)
  );

  fragColor = vec4(lit, 1.0);
}
