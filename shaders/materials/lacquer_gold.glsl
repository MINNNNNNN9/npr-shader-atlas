#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uGoldDensity;
uniform float uVeinScale;
uniform float uAnisoGloss;
uniform float uCelBands;
uniform vec3 uLacquerColor;
uniform vec3 uGoldColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"
#include "lighting/cel_lighting.glsl"
#include "lighting/anisotropic.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Subtle hand-brushed lacquer micro-grooves
  float brushNoise = fbmPerlin(vec2(vUv.x * 42.0, vUv.y * 6.0), 3);

  // Flowing domain-warped gold leaf veins (蒔繪描金雲紋)
  float warp = domainWarpFbm(vUv * uVeinScale, 1.35);
  float veinRibbon = 1.0 - smoothstep(0.018, 0.068, abs(warp - 0.52));

  // Worley maki-e gold dust / leaf flakes (撒金箔點)
  vec3 cell = worley2D(vUv * uGoldDensity, 0.92);
  float flakeThreshold = mix(0.10, 0.24, clamp(warp, 0.0, 1.0));
  float goldFlakes = (1.0 - smoothstep(flakeThreshold - 0.04, flakeThreshold, cell.x)) * step(0.45, cell.z);
  float goldMask = clamp(max(veinRibbon * 0.92, goldFlakes), 0.0, 1.0);

  // Deep lacquer body with subtle warm undertone
  vec3 lacquerAlbedo = mix(uLacquerColor * 0.82, uLacquerColor * 1.12, brushNoise);
  vec3 goldAlbedo = mix(uGoldColor * 0.88, uGoldColor * 1.24, 0.5 + 0.5 * sin(cell.z * 18.0 + uTime * 0.6));
  vec3 albedo = mix(lacquerAlbedo, goldAlbedo, goldMask);

  // Base stylized cel lighting
  vec3 lit = applyCelLighting(
    albedo,
    N,
    L,
    V,
    uCelBands,
    0.26,
    vec3(0.32, 0.26, 0.34),
    mix(uLacquerColor * 1.4, uGoldColor, goldMask)
  );

  // Dual-band Kajiya-Kay anisotropic lacquer & brushed gold sheen
  vec3 tangent = computeAnisotropicTangent(N, 0.35 + brushNoise * 0.18);
  float primaryExp = mix(18.0, 96.0, uAnisoGloss);
  float secondaryExp = mix(8.0, 38.0, uAnisoGloss);
  float anisoPrimary = anisotropicSpecular(N, tangent, L, V, (brushNoise - 0.5) * 0.22, primaryExp);
  float anisoSecondary = anisotropicSpecular(N, tangent, L, V, 0.18 + (brushNoise - 0.5) * 0.15, secondaryExp);

  vec3 sheenColor = mix(vec3(1.0, 0.94, 0.88), uGoldColor * 1.35, goldMask);
  lit += sheenColor * (anisoPrimary * (0.48 + goldMask * 0.42) + anisoSecondary * 0.22) * (0.35 + 0.65 * uAnisoGloss);

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
