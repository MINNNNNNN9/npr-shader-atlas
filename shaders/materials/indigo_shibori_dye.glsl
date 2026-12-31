#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uMotifScale;
uniform float uRingCount;
uniform float uDyeBleed;
uniform float uCelBands;
uniform vec3 uIndigoColor;
uniform vec3 uClothColor;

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

  // Fine plain-weave cotton fabric threads (棉布經緯纖維)
  float warpThread = sin(vUv.x * 165.0) * 0.5 + 0.5;
  float weftThread = sin(vUv.y * 165.0) * 0.5 + 0.5;
  float weave = mix(warpThread, weftThread, 0.5);

  // Concentric diamond-grid shibori tie-dye resist rings (三峽大菁藍染絞染同心花紋)
  vec2 tileUv = fract(vUv * uMotifScale) - 0.5;
  float radial = length(tileUv);
  float bleed = (fbmPerlin(vUv * uMotifScale * 3.6, 4) - 0.5) * 0.24 * uDyeBleed;
  float ringWave = sin((radial + bleed) * uRingCount * 12.566);
  float resistMask = smoothstep(-0.18, 0.32, ringWave) * (1.0 - smoothstep(0.32, 0.52, radial));

  // Organic indigo vat immersion depth variation
  float vatDepth = fbmPerlin(vUv * 4.5 + vec2(2.3, 6.1), 3);
  vec3 deepIndigo = mix(uIndigoColor * 0.72, uIndigoColor * 1.18, vatDepth);
  vec3 naturalCloth = uClothColor * (0.92 + 0.12 * weave);

  vec3 albedo = mix(deepIndigo, naturalCloth, clamp(resistMask, 0.0, 1.0));
  albedo *= 0.90 + 0.18 * weave;

  // Soft fabric cel lighting with cotton fuzz rim
  vec3 lit = applyCelLighting(
    albedo,
    N,
    L,
    V,
    uCelBands,
    0.34,
    vec3(0.30, 0.34, 0.48),
    mix(uIndigoColor * 1.4, uClothColor, 0.55)
  );

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
