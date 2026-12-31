#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uFrequency;
uniform float uSimplexMix;
uniform float uContourLines;
uniform float uDriftSpeed;
uniform vec3 uLowColor;
uniform vec3 uHighColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"

out vec4 fragColor;

void main() {
  vec2 p = vUv * uFrequency + vec2(uTime * 0.12 * uDriftSpeed, uTime * 0.06 * uDriftSpeed);
  float nPerlin = perlin2D(p);
  float nSimplex = simplex2D(p);
  float n = mix(nPerlin, nSimplex, uSimplexMix);

  vec3 col = mix(uLowColor, uHighColor, smoothstep(0.08, 0.92, n));

  if (uContourLines > 0.5) {
    float c = abs(fract(n * uContourLines) - 0.5);
    float line = 1.0 - smoothstep(0.02, 0.06, c);
    col = mix(col, vec3(0.96, 0.98, 1.0), line * 0.65);
  }

  // Subtle 3D shading so form stays readable on Sphere/Torus/Rock
  float shade = 0.78 + 0.22 * (dot(normalize(vNormal), normalize(uLightDir)) * 0.5 + 0.5);
  fragColor = vec4(clamp(col * shade, 0.0, 1.0), 1.0);
}
