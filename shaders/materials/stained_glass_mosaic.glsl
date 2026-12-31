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
uniform float uLeadWidth;
uniform float uGlassRipple;
uniform float uBacklightGlow;
uniform vec3 uGlassPrimary;
uniform vec3 uGlassAccent;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Voronoi stained-glass panes & dark lead came seams (鑲嵌彩繪玻璃與鉛線接縫)
  vec3 cell = worley2D(vUv * uCellScale, 0.92);
  float edgeDist = cell.y - cell.x;
  float leadMask = 1.0 - smoothstep(uLeadWidth * 0.6, uLeadWidth, edgeDist);

  // Hand-blown glass thickness ripple inside each pane
  float ripple = fbmPerlin(vUv * uCellScale * 2.4 + vec2(cell.z * 11.3, cell.z * 5.7), 3);
  float paneMix = fract(cell.z * 3.17);
  vec3 jewelA = mix(uGlassPrimary, uGlassAccent, smoothstep(0.15, 0.85, paneMix));
  vec3 jewelB = mix(uGlassAccent, vec3(0.95, 0.78, 0.34), fract(cell.z * 7.41));
  vec3 paneColor = mix(jewelA, jewelB, step(0.62, cell.z));
  paneColor *= 0.82 + 0.36 * mix(0.5, ripple, uGlassRipple);

  // Backlit stained-glass transmission + glossy specular highlight
  float ndotl = dot(N, L) * 0.5 + 0.5;
  float backlit = pow(clamp(dot(V, -L) * 0.5 + 0.5, 0.0, 1.0), 2.0) * uBacklightGlow;
  vec3 perturbedN = normalize(N + vec3((ripple - 0.5) * 0.24 * uGlassRipple, (cell.x - 0.5) * 0.12, 0.0));
  vec3 H = normalize(L + V);
  float spec = pow(max(dot(perturbedN, H), 0.0), 56.0);

  vec3 glassLit = paneColor * (0.42 + 0.65 * ndotl + backlit * 0.75) + vec3(1.0, 0.98, 0.94) * spec * 0.72;
  vec3 leadColor = vec3(0.09, 0.10, 0.13) * (0.65 + 0.35 * ndotl);

  vec3 finalCol = mix(glassLit, leadColor, leadMask);
  fragColor = vec4(clamp(finalCol, 0.0, 1.0), 1.0);
}
