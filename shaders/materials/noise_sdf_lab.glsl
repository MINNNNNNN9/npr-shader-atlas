#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uTileScale;
uniform float uSmoothK;
uniform float uBooleanMix;
uniform float uContourFreq;
uniform vec3 uInsideColor;
uniform vec3 uOutsideColor;

#include "math/sdf.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Repeated local SDF cell coordinates in [-1, 1]
  vec2 p = (fract(vUv * uTileScale) - 0.5) * 2.0;

  // Animated orbiting primitives: hexagon, rounded box, and circle
  vec2 orbitA = vec2(cos(uTime * 0.75), sin(uTime * 0.75)) * 0.28;
  vec2 orbitB = vec2(cos(-uTime * 0.6 + 1.5), sin(-uTime * 0.6 + 1.5)) * 0.26;

  float dHex = sdHexagon(p, 0.42);
  float dBox = sdRoundedBox(p - orbitA, vec2(0.28, 0.22), 0.06);
  float dCir = sdCircle(p - orbitB, 0.24);

  float dUnion = opSmoothUnion(dHex, dBox, uSmoothK);
  float dSub = opSmoothSubtraction(dCir, dUnion, uSmoothK * 0.8);
  float dInter = opSmoothIntersection(dHex, dBox, uSmoothK);

  // Blend between smooth union-subtract and smooth intersection
  float d = mix(dSub, dInter, uBooleanMix);

  // Classic Inigo Quilez-style SDF iso-distance field visualization
  vec3 baseCol = (d < 0.0) ? uInsideColor : uOutsideColor;
  baseCol *= 1.0 - exp(-5.0 * abs(d));
  float rings = 0.82 + 0.18 * cos(d * uContourFreq * 12.0);
  baseCol *= rings;

  // Crisp zero-crossing boundary highlight
  float border = 1.0 - smoothstep(0.0, 0.032, abs(d));
  baseCol = mix(baseCol, vec3(0.96, 0.98, 1.0), border);

  // Gentle 3D shading so geometry curvature stays legible
  float ndotl = dot(N, L) * 0.5 + 0.5;
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  vec3 lit = baseCol * (0.68 + 0.38 * ndotl) + vec3(0.45, 0.85, 1.0) * fresnel * 0.18;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
