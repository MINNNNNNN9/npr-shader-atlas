#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uCellScale;
uniform float uJitter;
uniform float uEdgeMode;
uniform float uCellIdTint;
uniform vec3 uCellColor;
uniform vec3 uBorderColor;

#include "math/hash.glsl"
#include "math/worley.glsl"

out vec4 fragColor;

void main() {
  vec2 p = vUv * uCellScale + vec2(uTime * 0.04, 0.0);
  vec3 w = worley2D(p, uJitter);
  float f1 = clamp(w.x, 0.0, 1.0);
  float edge = 1.0 - smoothstep(0.0, 0.14, w.y - w.x);

  float field = mix(f1, edge, uEdgeMode);
  vec3 base = mix(uCellColor * (0.72 + w.z * 0.56 * uCellIdTint), uBorderColor, field);

  float shade = 0.78 + 0.22 * (dot(normalize(vNormal), normalize(uLightDir)) * 0.5 + 0.5);
  fragColor = vec4(clamp(base * shade, 0.0, 1.0), 1.0);
}
