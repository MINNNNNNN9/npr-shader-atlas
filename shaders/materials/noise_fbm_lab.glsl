#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uBaseFreq;
uniform float uOctaves;
uniform float uRidgedMix;
uniform float uContourSteps;
uniform vec3 uValleyColor;
uniform vec3 uPeakColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/fbm.glsl"

out vec4 fragColor;

void main() {
  int oct = int(clamp(floor(uOctaves + 0.5), 1.0, 6.0));
  vec2 p = vUv * uBaseFreq + vec2(uTime * 0.03, 0.0);

  float f = fbmPerlin(p, oct);
  float r = ridgedFbm(p, oct);
  float h = mix(f, r, uRidgedMix);

  float stepped = floor(h * uContourSteps) / max(uContourSteps - 1.0, 1.0);
  vec3 col = mix(uValleyColor, uPeakColor, mix(h, stepped, 0.45));

  float shade = 0.76 + 0.24 * (dot(normalize(vNormal), normalize(uLightDir)) * 0.5 + 0.5);
  fragColor = vec4(clamp(col * shade, 0.0, 1.0), 1.0);
}
