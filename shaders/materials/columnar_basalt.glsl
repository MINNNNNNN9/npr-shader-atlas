#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uColumnScale;
uniform float uCrackWidth;
uniform float uWeathering;
uniform float uCelBands;
uniform vec3 uRockColor;
uniform vec3 uCreviceColor;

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

  // Stretch vertically to evoke Penghu / coastal columnar basalt joints
  vec2 columnUv = vec2(vUv.x * uColumnScale, vUv.y * uColumnScale * 0.38);
  vec3 cell = worley2D(columnUv, 0.65);
  float edgeDist = cell.y - cell.x;
  float crack = 1.0 - smoothstep(0.0, uCrackWidth, edgeDist);

  float strata = ridgedFbm(vec2(vUv.x * 4.0, vUv.y * 14.0), 4);
  float grain = perlin2D(vUv * 36.0);

  vec3 columnTint = uRockColor * (0.84 + cell.z * 0.28);
  vec3 weathered = mix(columnTint, columnTint * vec3(1.12, 1.05, 0.94), strata * uWeathering);
  vec3 albedo = mix(weathered, uCreviceColor, crack * 0.92);
  albedo *= 0.92 + grain * 0.14;

  vec3 perturbedN = normalize(N + vec3(edgeDist - 0.5, strata - 0.5, grain - 0.5) * 0.22);
  vec3 lit = applyCelLighting(
    albedo,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.3,
    vec3(0.48, 0.52, 0.62),
    vec3(0.84, 0.88, 0.95)
  );

  // Crisp edge highlight along hexagonal column ridges
  float ridgeHighlight = smoothstep(uCrackWidth, uCrackWidth + 0.08, edgeDist) * (1.0 - smoothstep(uCrackWidth + 0.08, uCrackWidth + 0.2, edgeDist));
  lit += vec3(0.12, 0.13, 0.15) * ridgeHighlight;

  fragColor = vec4(lit, 1.0);
}
