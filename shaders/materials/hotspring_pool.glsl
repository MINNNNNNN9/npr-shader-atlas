#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uSteamDrift;
uniform float uMineralSwirl;
uniform float uOpacityDepth;
uniform float uCelBands;
uniform vec3 uSpringColor;
uniform vec3 uSulfurSiltColor;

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

  vec2 driftUv = vUv * uMineralSwirl + vec2(uTime * 0.05 * uSteamDrift, uTime * 0.08 * uSteamDrift);
  float swirl = domainWarpFbm(driftUv, 1.15);
  float ripples = worley2D(vUv * 6.5 - vec2(0.0, uTime * 0.14 * uSteamDrift), 0.85).x;

  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.4);
  vec3 water = mix(uSpringColor, uSulfurSiltColor, smoothstep(0.32, 0.78, swirl * uOpacityDepth));
  water = mix(water, vec3(0.92, 0.96, 0.97), fresnel * 0.42 + smoothstep(0.65, 0.92, swirl) * 0.25);

  vec3 perturbedN = normalize(N + vec3((swirl - 0.5) * 0.2, (ripples - 0.5) * 0.15, (swirl - 0.5) * 0.2));
  vec3 lit = applyCelLighting(
    water,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.48,
    vec3(0.55, 0.68, 0.74),
    vec3(0.94, 0.98, 1.0)
  );

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
