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
uniform float uOrientation;
uniform float uCarrierFreq;
uniform float uBandwidth;
uniform vec3 uTroughColor;
uniform vec3 uCrestColor;

#include "math/hash.glsl"
#include "math/gabor.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Two-octave oriented Gabor directional wave packets
  vec2 flow = vec2(cos(uOrientation), sin(uOrientation)) * (uTime * 0.25);
  float g1 = gaborNoise2D(vUv * uCellScale + flow, uOrientation, uCarrierFreq, uBandwidth);
  float g2 = gaborNoise2D(vUv * uCellScale * 1.85 - flow * 0.6, uOrientation + 0.22, uCarrierFreq * 1.2, uBandwidth * 1.15);
  float field = clamp(g1 * 0.68 + g2 * 0.32, 0.0, 1.0);

  // Crisp wave-crest highlight line for spectral readability
  float crestLine = smoothstep(0.68, 0.88, field);
  vec3 baseCol = mix(uTroughColor, uCrestColor, smoothstep(0.15, 0.85, field));
  baseCol += uCrestColor * crestLine * 0.28;

  // Subtle 3D shading
  float ndotl = dot(N, L) * 0.5 + 0.5;
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  vec3 lit = baseCol * (0.64 + 0.42 * ndotl) + uCrestColor * fresnel * 0.22;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
