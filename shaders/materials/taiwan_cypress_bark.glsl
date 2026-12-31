#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uStripDensity;
uniform float uRidgeDepth;
uniform float uLichenAmount;
uniform float uCelBands;
uniform vec3 uCypressColor;
uniform vec3 uLichenColor;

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

  // Long fibrous vertical bark strips characteristic of Formosan Red Cypress (紅檜縱向纖維樹皮)
  float warp = fbmPerlin(vec2(vUv.x * uStripDensity * 0.4, vUv.y * 2.2), 3);
  vec2 barkUv = vec2(vUv.x * uStripDensity + (warp - 0.5) * 1.4, vUv.y * 2.6);
  float fiberRidge = ridgedFbm(barkUv, 4);
  float fineFiber = fbmPerlin(vec2(barkUv.x * 3.8, barkUv.y * 1.2), 3);

  // Deep vertical peeling furrows
  float furrow = smoothstep(0.18, 0.72, fiberRidge);
  vec3 darkFurrow = uCypressColor * vec3(0.42, 0.34, 0.30);
  vec3 warmStrip = mix(uCypressColor * 0.92, uCypressColor * 1.28, fineFiber);
  vec3 barkAlbedo = mix(darkFurrow, warmStrip, mix(1.0, furrow, uRidgeDepth));

  // High-altitude cloud-forest pale-green lichen & moss patches (檜木霧林地衣)
  vec3 lichenCell = worley2D(vUv * 11.0 + vec2(warp * 0.8), 0.9);
  float lichenNoise = fbmPerlin(vUv * 7.5 + vec2(3.4, 8.1), 4);
  float upwardBias = smoothstep(-0.15, 0.65, N.y) * 0.45 + 0.55;
  float lichenMask = smoothstep(0.72 - uLichenAmount * 0.48, 0.84 - uLichenAmount * 0.38, lichenNoise * upwardBias + (1.0 - lichenCell.x) * 0.25);

  vec3 albedo = mix(barkAlbedo, uLichenColor * (0.85 + 0.3 * fineFiber), clamp(lichenMask, 0.0, 1.0));

  // Perturb normal across bark ridges
  vec3 perturbedN = normalize(N + vec3((furrow - 0.5) * 0.22 * uRidgeDepth, 0.0, (fineFiber - 0.5) * 0.1));

  // Stylized warm cloud-forest cel lighting
  vec3 lit = applyCelLighting(
    albedo,
    perturbedN,
    L,
    V,
    uCelBands,
    0.28,
    vec3(0.38, 0.34, 0.42),
    vec3(0.95, 0.86, 0.72)
  );

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
