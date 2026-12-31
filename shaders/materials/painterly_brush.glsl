#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uBrushScale;
uniform float uStrokeAngle;
uniform float uCanvasGrain;
uniform float uCelBands;
uniform vec3 uWarmPigment;
uniform vec3 uCoolPigment;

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

  float c = cos(uStrokeAngle);
  float s = sin(uStrokeAngle);
  mat2 rot = mat2(c, -s, s, c);

  vec2 strokeUv = rot * (vUv * uBrushScale);
  strokeUv.x *= 3.8; // Elongated directional bristles
  float bristle = fbmPerlin(strokeUv, 4);
  float dab = worley2D(rot * vUv * (uBrushScale * 0.85), 0.95).z;

  float ndotl = dot(N, normalize(uLightDir)) * 0.5 + 0.5;
  float warpedLight = clamp(ndotl + (bristle - 0.5) * 0.28 + (dab - 0.5) * 0.12, 0.0, 1.0);
  float quantized = floor(warpedLight * uCelBands) / max(uCelBands - 1.0, 1.0);

  vec3 pigment = mix(uCoolPigment, uWarmPigment, quantized);
  pigment *= 0.9 + bristle * 0.2;

  // Woven canvas texture overlay
  float weave = (sin(vUv.x * 260.0) * sin(vUv.y * 260.0)) * 0.5 + 0.5;
  pigment = mix(pigment, pigment * (0.9 + weave * 0.18), uCanvasGrain);

  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  pigment += uWarmPigment * smoothstep(0.55, 0.9, fresnel) * 0.18;

  fragColor = vec4(pigment, 1.0);
}
