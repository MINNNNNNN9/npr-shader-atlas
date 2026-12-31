#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uCrackleScale;
uniform float uCrackleWidth;
uniform float uGlazeGloss;
uniform float uPoolingDepth;
uniform vec3 uCeladonColor;
uniform vec3 uCrackleInk;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"
#include "lighting/matcap.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);

  // Two-scale ceramic crackle glaze (開片冰裂紋: primary + secondary fine network)
  vec3 primaryCell = worley2D(vUv * uCrackleScale, 0.88);
  vec3 secondaryCell = worley2D(vUv * uCrackleScale * 2.3 + vec2(3.7, 1.4), 0.85);
  float crackPrimary = 1.0 - smoothstep(0.0, uCrackleWidth, primaryCell.y - primaryCell.x);
  float crackSecondary = (1.0 - smoothstep(0.0, uCrackleWidth * 0.65, secondaryCell.y - secondaryCell.x)) * 0.55;
  float crackle = clamp(crackPrimary + crackSecondary, 0.0, 1.0);

  // Thicker celadon glaze pooling toward bottom & concave areas
  float pool = clamp((1.0 - vUv.y) * 0.65 + fbmPerlin(vUv * 4.5, 3) * 0.35, 0.0, 1.0) * uPoolingDepth;
  vec3 glaze = mix(uCeladonColor * 1.12, uCeladonColor * 0.72, pool);
  glaze = mix(glaze, uCrackleInk, crackle * 0.78);

  vec3 perturbedN = normalize(N + vec3((primaryCell.x - 0.5) * 0.08, (secondaryCell.x - 0.5) * 0.06, 0.0));
  vec2 mUv = computeMatcapUv(perturbedN, V);
  vec3 lit = sampleProceduralMatcap(mUv, glaze, vec3(0.92, 0.99, 0.96), uGlazeGloss);

  fragColor = vec4(lit, 1.0);
}
