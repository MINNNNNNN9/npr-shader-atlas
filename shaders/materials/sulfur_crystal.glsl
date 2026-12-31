#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uCrystalScale;
uniform float uCrustCoverage;
uniform float uVentGlow;
uniform float uCelBands;
uniform vec3 uSulfurColor;
uniform vec3 uAshRockColor;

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

  vec3 facets = worley2D(vUv * uCrystalScale, 0.85);
  float ridge = ridgedFbm(vUv * 6.5, 4);
  float crustMask = smoothstep(1.0 - uCrustCoverage, 1.0 - uCrustCoverage + 0.22, ridge * 0.68 + (1.0 - facets.x) * 0.52);

  vec3 crystalTint = mix(uSulfurColor * 0.82, uSulfurColor * 1.18, facets.z);
  vec3 ashTint = uAshRockColor * (0.8 + perlin2D(vUv * 24.0) * 0.3);
  vec3 albedo = mix(ashTint, crystalTint, crustMask);

  vec3 perturbedN = normalize(N + vec3((facets.x - 0.5) * 0.32, (facets.y - facets.x) * 0.25, (ridge - 0.5) * 0.2));
  vec3 lit = applyCelLighting(
    albedo,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.35,
    vec3(0.48, 0.45, 0.40),
    vec3(1.0, 0.94, 0.55)
  );

  // Subtle geothermal vent fissure glow
  float ventCrack = (1.0 - smoothstep(0.0, 0.08, facets.y - facets.x)) * (1.0 - crustMask);
  float pulse = 0.78 + 0.22 * sin(uTime * 1.8);
  lit += vec3(1.0, 0.48, 0.14) * ventCrack * uVentGlow * pulse;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
