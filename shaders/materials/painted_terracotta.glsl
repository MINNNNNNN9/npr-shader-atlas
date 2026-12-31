#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uBandCount;
uniform float uPatternScale;
uniform float uBurnishSheen;
uniform float uCelBands;
uniform vec3 uTerracottaColor;
uniform vec3 uSlipPigmentColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/fbm.glsl"
#include "lighting/cel_lighting.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Subtle wheel-thrown clay rings and kiln fire-blush gradient (素燒窯變與拉坯輪紋)
  float wheelRings = sin(vUv.y * 95.0 + fbmPerlin(vUv * 8.0, 3) * 2.4) * 0.5 + 0.5;
  float kilnBlush = fbmPerlin(vUv * 3.2 + vec2(1.7, 4.3), 4);
  vec3 clayBase = mix(uTerracottaColor * 0.84, uTerracottaColor * 1.18, kilnBlush);
  clayBase *= 0.94 + 0.10 * wheelRings;

  // Painted geometric slip bands: horizontal borders + zigzag wave motif (彩陶幾何彩帶)
  float bandY = fract(vUv.y * uBandCount);
  float borderLines = smoothstep(0.06, 0.02, abs(bandY - 0.20)) + smoothstep(0.06, 0.02, abs(bandY - 0.80));
  float inBand = step(0.22, bandY) * step(bandY, 0.78);

  float zigzag = abs(fract(vUv.x * uPatternScale) - 0.5) * 2.0;
  float waveDist = abs((bandY - 0.5) * 3.2 - (zigzag - 0.5) * 1.25);
  float zigzagLine = (1.0 - smoothstep(0.10, 0.22, waveDist)) * inBand;

  // Hand-painted pigment edge wear
  float brushWear = fbmPerlin(vUv * 18.0, 3);
  float paintMask = clamp((borderLines + zigzagLine) * smoothstep(0.22, 0.65, brushWear + 0.25), 0.0, 1.0);

  vec3 albedo = mix(clayBase, uSlipPigmentColor * (0.9 + 0.2 * brushWear), paintMask);

  // Warm stylized cel lighting + subtle hand-burnished terracotta specular sheen
  vec3 lit = applyCelLighting(
    albedo,
    N,
    L,
    V,
    uCelBands,
    0.22,
    vec3(0.42, 0.30, 0.28),
    vec3(0.98, 0.82, 0.64)
  );

  vec3 H = normalize(L + V);
  float burnish = pow(max(dot(N, H), 0.0), mix(14.0, 48.0, uBurnishSheen));
  lit += vec3(1.0, 0.90, 0.78) * burnish * uBurnishSheen * 0.32;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
