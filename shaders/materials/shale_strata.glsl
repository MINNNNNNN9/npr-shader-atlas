#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uStrataFreq;
uniform float uTiltAngle;
uniform float uFractureDepth;
uniform float uCelBands;
uniform vec3 uShaleDark;
uniform vec3 uShaleWarm;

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

  float c = cos(uTiltAngle);
  float s = sin(uTiltAngle);
  vec2 tilted = mat2(c, -s, s, c) * vUv;

  float fold = fbmPerlin(tilted * vec2(2.4, 5.0), 4) * 0.35;
  float layerCoord = (tilted.y + fold) * uStrataFreq;
  float band = fract(layerCoord);
  float layerId = hash12(vec2(floor(layerCoord), 1.7));

  float cleavage = 1.0 - smoothstep(0.0, 0.14, min(band, 1.0 - band));
  float flake = ridgedFbm(tilted * vec2(6.0, 18.0), 4);

  vec3 rock = mix(uShaleDark, uShaleWarm, layerId * 0.72 + flake * 0.28);
  rock *= 1.0 - cleavage * uFractureDepth * 0.58;

  vec3 perturbedN = normalize(N + vec3((flake - 0.5) * 0.2, (cleavage - 0.5) * uFractureDepth * 0.35, 0.0));
  vec3 lit = applyCelLighting(
    rock,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.24,
    vec3(0.42, 0.46, 0.56),
    vec3(0.82, 0.86, 0.92)
  );

  fragColor = vec4(lit, 1.0);
}
