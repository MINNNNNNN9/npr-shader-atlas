#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uWaveScale;
uniform float uFlowSpeed;
uniform float uFoamThreshold;
uniform float uCelBands;
uniform vec3 uDeepColor;
uniform vec3 uShallowColor;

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
  vec2 flowUv = vUv * uWaveScale + vec2(uTime * 0.14 * uFlowSpeed, -uTime * 0.08 * uFlowSpeed);

  float swell = domainWarpFbm(flowUv, 1.35);
  vec3 cell = worley2D(flowUv * 2.2 - vec2(uTime * 0.22 * uFlowSpeed, uTime * 0.11 * uFlowSpeed), 0.9);

  // Couple real 3D displaced wave elevation into crest foam & turquoise subsurface tint
  float upMask = smoothstep(0.35, 0.85, N.y);
  float waveHeightBoost = clamp(vLocalPos.y * 1.65, -0.25, 0.45) * upMask;
  float crest = smoothstep(uFoamThreshold, uFoamThreshold + 0.14, swell + (cell.y - cell.x) * 0.35 + waveHeightBoost * 0.48);

  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.6);
  vec3 waterBase = mix(
    uDeepColor,
    uShallowColor,
    clamp(swell * 0.78 + fresnel * 0.52 + max(waveHeightBoost, 0.0) * 0.75, 0.0, 1.0)
  );

  vec3 perturbedN = normalize(N + vec3(swell - 0.5, (cell.x - 0.5) * 0.5, swell - 0.5) * 0.24);
  vec3 lit = applyCelLighting(
    waterBase,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.45,
    vec3(0.42, 0.52, 0.68),
    vec3(0.55, 0.92, 0.96)
  );

  vec3 foamColor = vec3(0.92, 0.97, 0.99);
  vec3 finalColor = mix(lit, foamColor, crest * 0.88);
  fragColor = vec4(finalColor, 1.0);
}
