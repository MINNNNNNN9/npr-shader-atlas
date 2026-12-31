#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uBarkScale;
uniform float uFissureDepth;
uniform float uTideLine;
uniform float uCelBands;
uniform vec3 uBarkColor;
uniform vec3 uSaltCrustColor;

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
  vec3 L = normalize(uLightDir);

  // Anisotropic vertical mangrove bark ridges & fissures
  vec2 barkUv = vec2(vUv.x * uBarkScale * 2.2, vUv.y * uBarkScale * 0.55);
  float warp = fbmPerlin(barkUv * 0.8, 3) * 0.65;
  vec3 ridgeCell = worley2D(barkUv + vec2(warp, 0.0), 0.78);
  float fissure = 1.0 - smoothstep(0.0, 0.14, ridgeCell.y - ridgeCell.x);
  float fineGrain = fbmPerlin(vec2(vUv.x * 28.0, vUv.y * 8.0), 4);

  // Brackish tidal salt-crust & damp mudline toward base (水筆仔潮線鹽霜)
  float tideNoise = fbmPerlin(vUv * 6.5, 3) * 0.14;
  float tideMask = 1.0 - smoothstep(uTideLine - 0.08, uTideLine + 0.08, vUv.y + tideNoise);
  float saltBand = smoothstep(uTideLine - 0.06, uTideLine + 0.02, vUv.y + tideNoise)
                 * (1.0 - smoothstep(uTideLine + 0.02, uTideLine + 0.14, vUv.y + tideNoise));

  vec3 dryBark = uBarkColor * (0.76 + fineGrain * 0.42);
  dryBark = mix(dryBark, uBarkColor * 0.34, fissure * uFissureDepth);
  vec3 wetBark = dryBark * 0.62;
  vec3 base = mix(dryBark, wetBark, tideMask * 0.85);
  base = mix(base, uSaltCrustColor, saltBand * (0.55 + fineGrain * 0.45));

  vec3 perturbedN = normalize(N + vec3((fineGrain - 0.5) * 0.18 - fissure * 0.25 * uFissureDepth, 0.0, 0.0));
  vec3 lit = applyCelLighting(
    base,
    perturbedN,
    L,
    V,
    uCelBands,
    0.18 + tideMask * 0.35,
    vec3(0.32, 0.36, 0.42),
    mix(vec3(0.92, 0.86, 0.72), vec3(0.68, 0.84, 0.88), tideMask)
  );

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
