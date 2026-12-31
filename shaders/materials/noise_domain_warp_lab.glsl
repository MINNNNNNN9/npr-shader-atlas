#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uFlowScale;
uniform float uWarpStrength;
uniform float uFlowSpeed;
uniform float uContrast;
uniform vec3 uDeepInk;
uniform vec3 uMistHighlight;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/fbm.glsl"

out vec4 fragColor;

void main() {
  vec2 p = vUv * uFlowScale + vec2(uTime * 0.08 * uFlowSpeed, -uTime * 0.05 * uFlowSpeed);
  float w = domainWarpFbm(p, uWarpStrength);
  float shaped = pow(clamp(w, 0.0, 1.0), uContrast);

  vec3 col = mix(uDeepInk, uMistHighlight, shaped);
  float shade = 0.78 + 0.22 * (dot(normalize(vNormal), normalize(uLightDir)) * 0.5 + 0.5);
  fragColor = vec4(clamp(col * shade, 0.0, 1.0), 1.0);
}
