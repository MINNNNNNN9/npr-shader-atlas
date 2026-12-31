#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uFractureScale;
uniform float uRippleSharpness;
uniform float uGlassGloss;
uniform float uSheenTint;
uniform vec3 uObsidianColor;
uniform vec3 uEdgeSheenColor;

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

  // Conchoidal fracture facets (貝殼狀斷口弧紋)
  vec3 cell = worley2D(vUv * uFractureScale, 0.86);
  float facetEdge = 1.0 - smoothstep(0.0, 0.08, cell.y - cell.x);
  float conchoidal = sin(cell.x * 26.0 + fbmPerlin(vUv * uFractureScale * 1.4, 3) * 3.5);
  float ripple = pow(0.5 + 0.5 * conchoidal, max(1.0, uRippleSharpness));

  // Perturb normal across glassy fracture steps
  vec3 perturbedN = normalize(
    N + vec3((ripple - 0.5) * 0.16, (cell.x - 0.5) * 0.14, facetEdge * 0.1)
  );

  // View-space procedural MatCap for razor-sharp volcanic glass reflection
  vec2 mUv = computeMatcapUv(perturbedN, V);
  vec3 glassBase = mix(uObsidianColor * 0.78, uObsidianColor * 1.25, ripple * 0.65 + facetEdge * 0.35);
  vec3 lit = sampleProceduralMatcap(mUv, glassBase, uEdgeSheenColor, uGlassGloss);

  // Subtle grazing-angle mineral iridescence along fracture edges
  float fresnel = pow(1.0 - max(dot(perturbedN, V), 0.0), 3.0);
  lit += uEdgeSheenColor * (fresnel * 0.55 + facetEdge * 0.28) * uSheenTint;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
