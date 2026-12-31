#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uVeinCount;
uniform float uWindSway;
uniform float uPlumeGlow;
uniform float uCelBands;
uniform vec3 uBladeColor;
uniform vec3 uPlumeColor;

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
  vec3 L = normalize(uLightDir);

  float sway = sin(vUv.y * 5.0 + uTime * 1.4 * uWindSway) * 0.08 * uWindSway;
  vec2 bladeUv = vec2(vUv.x + sway, vUv.y);

  // Parallel grass leaf veins + feathery autumn plume tip gradient
  float veins = sin(bladeUv.x * uVeinCount * 6.28318) * 0.5 + 0.5;
  float plumeNoise = fbmPerlin(vec2(bladeUv.x * 16.0, bladeUv.y * 6.0), 4);
  float tipMask = smoothstep(0.35, 0.85, bladeUv.y * 0.75 + plumeNoise * 0.45);

  vec3 leaf = mix(uBladeColor * 0.82, uBladeColor * 1.15, veins * 0.7 + plumeNoise * 0.3);
  vec3 albedo = mix(leaf, uPlumeColor, tipMask);

  vec3 perturbedN = normalize(N + vec3((veins - 0.5) * 0.24, (plumeNoise - 0.5) * 0.18, 0.0));
  vec3 lit = applyCelLighting(
    albedo,
    perturbedN,
    L,
    V,
    uCelBands,
    0.55 * uPlumeGlow,
    vec3(0.46, 0.48, 0.36),
    vec3(1.0, 0.94, 0.72)
  );

  // Back-lit golden rim along silvergrass plumes
  float backGlow = pow(clamp(dot(V, -L), 0.0, 1.0), 3.0) * tipMask * uPlumeGlow * 0.45;
  fragColor = vec4(clamp(lit + vec3(1.0, 0.92, 0.68) * backGlow, 0.0, 1.0), 1.0);
}
