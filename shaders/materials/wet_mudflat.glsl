#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uPuddleLevel;
uniform float uRainRippleSpeed;
uniform float uMudScale;
uniform float uCelBands;
uniform vec3 uMudColor;
uniform vec3 uSkyReflectColor;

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

  float height = fbmPerlin(vUv * uMudScale, 5);
  float puddleMask = 1.0 - smoothstep(uPuddleLevel - 0.06, uPuddleLevel + 0.06, height);

  // Expanding concentric raindrop ripples inside puddles
  vec3 dropCell = worley2D(vUv * 8.0, 0.9);
  float phase = fract(uTime * 0.45 * uRainRippleSpeed + dropCell.z * 5.3);
  float ring = exp(-abs(dropCell.x - phase * 0.48) * 32.0) * (1.0 - phase) * puddleMask;

  vec3 dryMud = uMudColor * (0.86 + perlin2D(vUv * 26.0) * 0.24);
  vec3 wetMud = uMudColor * 0.46;
  vec3 base = mix(dryMud, wetMud, smoothstep(uPuddleLevel + 0.14, uPuddleLevel - 0.02, height));

  vec3 perturbedN = normalize(N + vec3((height - 0.5) * (1.0 - puddleMask) * 0.26 + ring * 0.25, ring * 0.25, 0.0));
  vec3 lit = applyCelLighting(
    base,
    perturbedN,
    L,
    V,
    uCelBands,
    0.25 + puddleMask * 0.4,
    vec3(0.42, 0.44, 0.50),
    uSkyReflectColor
  );

  // Stylized Fresnel sky reflection in rain puddles
  float fresnel = pow(1.0 - max(dot(perturbedN, V), 0.0), 2.2);
  vec3 finalColor = mix(lit, uSkyReflectColor * (0.85 + ring * 0.5), puddleMask * (0.35 + fresnel * 0.55));
  fragColor = vec4(clamp(finalColor, 0.0, 1.0), 1.0);
}
