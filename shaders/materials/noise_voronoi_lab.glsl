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
uniform float uMetricMix;
uniform float uCrackWidth;
uniform vec3 uCellColor;
uniform vec3 uCrackColor;

#include "math/hash.glsl"
#include "math/voronoi_cracks.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  vec2 uv = vUv * uCellScale + vec2(uTime * 0.08, -uTime * 0.05);

  // Exact Euclidean Voronoi border distance + multi-metric Worley field
  vec3 exactV = voronoiEdge2D(uv, uJitter);
  vec3 metricV = worleyMetric2D(uv, uJitter, uMetricMix);

  // Blend exact border distance (Euclidean) with metric F2-F1 as metric shifts toward Manhattan/Chebyshev
  float edgeDist = mix(exactV.x, metricV.y, smoothstep(0.0, 0.35, uMetricMix));
  float cellId = mix(exactV.z, metricV.z, smoothstep(0.0, 0.35, uMetricMix));

  // Crisp uniform crack network & raised bevel profile
  float crackMask = 1.0 - smoothstep(uCrackWidth * 0.45, uCrackWidth * 1.15, edgeDist);
  float bevel = smoothstep(uCrackWidth, uCrackWidth + 0.14, edgeDist);
  float isolines = 0.5 + 0.5 * sin(edgeDist * 38.0 - uTime * 1.8);
  float contour = smoothstep(0.84, 0.96, isolines) * (1.0 - crackMask) * 0.22;

  vec3 cellTint = uCellColor * (0.78 + 0.42 * cellId) * (0.76 + 0.24 * bevel);
  vec3 surfaceCol = mix(cellTint + vec3(contour), uCrackColor, crackMask);

  // Clean 3D studio shading
  float ndotl = dot(N, L) * 0.5 + 0.5;
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  vec3 lit = surfaceCol * (0.62 + 0.44 * ndotl) + uCrackColor * fresnel * 0.18;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
