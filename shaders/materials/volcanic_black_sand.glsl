#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uRippleScale;
uniform float uSparkleDensity;
uniform float uWetness;
uniform float uCelBands;
uniform vec3 uSandColor;
uniform vec3 uWetSheenColor;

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

  // Wind & tide sand ripples
  float warp = fbmPerlin(vUv * 4.0, 3) * 1.4;
  float ripple = sin((vUv.y * uRippleScale + warp) * 6.28318) * 0.5 + 0.5;
  float microGrain = hash12(floor(vUv * 260.0));

  // Wet tidal patch mask
  float wetMask = smoothstep(1.0 - uWetness, 1.0 - uWetness + 0.25, fbmPerlin(vUv * 3.2 + vec2(0.0, uTime * 0.03), 4));

  vec3 sandBase = mix(uSandColor * 0.78, uSandColor * 1.18, ripple * 0.65 + microGrain * 0.35);
  sandBase = mix(sandBase, sandBase * 0.58, wetMask * 0.75);

  vec3 perturbedN = normalize(N + vec3((ripple - 0.5) * 0.22, (microGrain - 0.5) * 0.16, (ripple - 0.5) * 0.18));
  vec3 lit = applyCelLighting(
    sandBase,
    perturbedN,
    L,
    V,
    uCelBands,
    0.22 + wetMask * 0.35,
    vec3(0.45, 0.48, 0.58),
    uWetSheenColor
  );

  // Volcanic mineral micro-glint (pyroxene / magnetite sparkle)
  vec3 H = normalize(L + V);
  float specAlign = pow(max(dot(perturbedN, H), 0.0), 18.0);
  float glintSeed = hash12(floor(vUv * 320.0) + floor(V.xy * 12.0));
  float glint = step(1.0 - uSparkleDensity * 0.16, glintSeed) * smoothstep(0.15, 0.65, specAlign);

  vec3 finalColor = lit + uWetSheenColor * glint * 0.95;
  fragColor = vec4(clamp(finalColor, 0.0, 1.0), 1.0);
}
