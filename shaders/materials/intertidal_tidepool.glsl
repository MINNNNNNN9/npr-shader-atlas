#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uPoolCoverage;
uniform float uCausticScale;
uniform float uCausticSpeed;
uniform float uCelBands;
uniform vec3 uPoolWaterColor;
uniform vec3 uReefRockColor;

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

  // Coastal reef basin topography separating rock rim from shallow tidepool (潮間帶礁岩池盆)
  float basinHeight = fbmPerlin(vUv * 4.2, 4);
  float waterMask = 1.0 - smoothstep(uPoolCoverage - 0.06, uPoolCoverage + 0.04, basinHeight);
  float foamRing = smoothstep(uPoolCoverage - 0.08, uPoolCoverage - 0.01, basinHeight)
                 * (1.0 - smoothstep(uPoolCoverage - 0.01, uPoolCoverage + 0.05, basinHeight));

  // Dual-layer animated Worley water caustics (雙層動態水底焦散光網)
  vec2 driftA = vec2(uTime * 0.16 * uCausticSpeed, uTime * 0.11 * uCausticSpeed);
  vec2 driftB = vec2(-uTime * 0.12 * uCausticSpeed, uTime * 0.18 * uCausticSpeed);
  vec3 cA = worley2D(vUv * uCausticScale + driftA, 0.9);
  vec3 cB = worley2D(vUv * uCausticScale * 1.35 + driftB, 0.9);
  float causticA = 1.0 - smoothstep(0.0, 0.14, cA.y - cA.x);
  float causticB = 1.0 - smoothstep(0.0, 0.14, cB.y - cB.x);
  float caustics = clamp((causticA + causticB) * 0.65, 0.0, 1.0);

  // Submerged coastal pebbles & reef rock micro-texture
  vec3 pebbles = worley2D(vUv * 15.0, 0.92);
  vec3 rockAlbedo = mix(uReefRockColor * 0.72, uReefRockColor * 1.22, smoothstep(0.1, 0.85, pebbles.x));

  // Shallow translucent turquoise water over submerged stone bed
  float poolDepth = clamp((uPoolCoverage - basinHeight) / max(uPoolCoverage, 0.1), 0.0, 1.0);
  vec3 poolBed = mix(rockAlbedo * 0.78, uPoolWaterColor, 0.45 + 0.48 * poolDepth);
  poolBed += vec3(0.75, 0.98, 1.0) * caustics * (0.45 + 0.45 * poolDepth);

  vec3 albedo = mix(rockAlbedo, poolBed, waterMask);
  albedo = mix(albedo, vec3(0.92, 0.97, 0.99), foamRing * 0.62);

  // Stylized cel lighting + Fresnel sky reflection over water surface
  vec3 lit = applyCelLighting(
    albedo,
    N,
    L,
    V,
    uCelBands,
    0.26,
    vec3(0.32, 0.38, 0.46),
    vec3(0.72, 0.94, 1.0)
  );

  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.2);
  lit += vec3(0.72, 0.92, 1.0) * fresnel * waterMask * 0.48;

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
