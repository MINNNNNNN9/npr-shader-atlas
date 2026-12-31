#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uSoilScale;
uniform float uCrackIntensity;
uniform float uPebbleDensity;
uniform float uCelBands;
uniform vec3 uRedEarthColor;
uniform vec3 uDryClayColor;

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

  float strata = fbmPerlin(vec2(vUv.x * uSoilScale * 0.8, vUv.y * uSoilScale * 2.1), 5);
  vec3 crackCell = worley2D(vUv * uSoilScale * 1.6, 0.95);
  float cracks = (1.0 - smoothstep(0.0, 0.08, crackCell.y - crackCell.x)) * uCrackIntensity;

  vec3 pebbles = worley2D(vUv * uSoilScale * 5.2, 0.9);
  float pebbleMask = smoothstep(0.28, 0.16, pebbles.x) * uPebbleDensity;

  vec3 earth = mix(uRedEarthColor, uDryClayColor, smoothstep(0.32, 0.72, strata));
  earth = mix(earth, vec3(0.42, 0.34, 0.28), pebbleMask * 0.7);
  earth = mix(earth, uRedEarthColor * 0.35, cracks);

  vec3 perturbedN = normalize(N + vec3(strata - 0.5, pebbleMask * 0.4, cracks * -0.4) * 0.24);
  vec3 lit = applyCelLighting(
    earth,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.2,
    vec3(0.54, 0.38, 0.36),
    vec3(0.95, 0.76, 0.62)
  );

  fragColor = vec4(lit, 1.0);
}
