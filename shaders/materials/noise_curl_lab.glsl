#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uFieldScale;
uniform float uVorticity;
uniform float uFlowSpeed;
uniform float uStreamlines;
uniform vec3 uBaseFieldColor;
uniform vec3 uEddyGlowColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/fbm.glsl"
#include "math/curl.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Two-step advected divergence-free curl flow field
  vec2 p = vUv * uFieldScale + vec2(uTime * 0.14 * uFlowSpeed, -uTime * 0.09 * uFlowSpeed);
  vec2 vel1 = curlNoise2D(p, 0.045);
  vec2 advected = p + vel1 * (0.28 * uVorticity);
  vec2 vel2 = curlNoise2D(advected, 0.045);

  float speed = clamp(length(vel2) * 0.72, 0.0, 1.0);
  float potential = fbmPerlin(advected * 1.15, 4);

  // Stylized streamline bands along the advected potential field
  float bandFreq = max(2.0, uStreamlines);
  float contour = abs(fract(potential * bandFreq + speed * 0.6) - 0.5);
  float lines = 1.0 - smoothstep(0.03, 0.11, contour);

  vec3 flowCol = mix(uBaseFieldColor, uEddyGlowColor, smoothstep(0.12, 0.88, speed));
  flowCol += uEddyGlowColor * lines * 0.42;

  // Subtle directional shading so 3D form remains readable on curved meshes
  float ndotl = dot(N, L) * 0.5 + 0.5;
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  vec3 lit = flowCol * (0.62 + 0.46 * ndotl) + uEddyGlowColor * fresnel * 0.24;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
