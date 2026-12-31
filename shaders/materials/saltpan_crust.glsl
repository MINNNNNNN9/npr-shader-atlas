#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uPlateScale;
uniform float uCrackWidth;
uniform float uBrineLevel;
uniform float uCrystalSSS;
uniform vec3 uSaltColor;
uniform vec3 uBrineColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/fbm.glsl"
#include "math/voronoi_cracks.glsl"
#include "lighting/sss.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Subtle organic warp so polygonal salt-pan crusts look sun-dried
  vec2 warp = vec2(
    fbmPerlin(vUv * uPlateScale * 0.65, 3),
    fbmPerlin(vUv * uPlateScale * 0.65 + vec2(4.7, 9.2), 3)
  ) - 0.5;
  vec2 p = vUv * uPlateScale + warp * 0.28;

  // Primary salt-crust plates + secondary fine crystal cracks
  vec3 primaryV = voronoiEdge2D(p, 0.88);
  vec3 microV = voronoiEdge2D(p * 2.7 + vec2(3.1, 1.9), 0.92);

  float crackMask = 1.0 - smoothstep(uCrackWidth * 0.4, uCrackWidth * 1.15, primaryV.x);
  float ridgeMask = smoothstep(uCrackWidth * 0.6, uCrackWidth * 2.4, primaryV.x) *
                    (1.0 - smoothstep(uCrackWidth * 2.4, uCrackWidth * 5.2, primaryV.x));
  float microGrain = fbmPerlin(vUv * uPlateScale * 6.5, 4);

  // Shallow brine pooling inside fissures and low plate hollows
  float ripple = 0.5 + 0.5 * sin(vUv.x * 28.0 + uTime * 1.4 + warp.y * 6.0);
  float brineMask = clamp(crackMask * 0.92 + smoothstep(1.0 - uBrineLevel * 0.65, 1.0, 1.0 - primaryV.y) * uBrineLevel * 0.45, 0.0, 1.0);

  // Salt crystal albedo: sun-bleached warm white with crystalline ridges
  vec3 crustTone = uSaltColor * (0.86 + 0.16 * primaryV.z + 0.10 * microGrain);
  crustTone += vec3(0.10, 0.09, 0.08) * ridgeMask;
  crustTone = mix(crustTone, crustTone * 0.90, (1.0 - smoothstep(0.01, 0.06, microV.x)) * 0.35);

  vec3 brineTone = mix(uBrineColor * 0.72, uBrineColor * 1.18, ripple * 0.35 + 0.45);
  vec3 albedo = mix(crustTone, brineTone, brineMask);

  // Wrapped diffuse + Fake SSS warm amber-pink crystal glow along raised salt ridges
  float diff = wrappedDiffuse(N, L, 0.35);
  float sss = fakeSSS(N, L, V, 0.42, 3.0, (0.45 + 0.95 * ridgeMask) * (1.0 - brineMask * 0.7));
  vec3 sssTint = vec3(1.0, 0.84, 0.70);

  // Brine mirror reflection & micro-crystal sparkle glints
  vec3 H = normalize(L + V);
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.2);
  float brineSpec = pow(max(dot(N, H), 0.0), 48.0) * brineMask * 0.75;
  float sparkleHash = hash12(floor(vUv * 180.0 + N.xy * 12.0));
  float sparkle = step(0.975, sparkleHash) * pow(max(dot(N, H), 0.0), 8.0) * (1.0 - brineMask) * 0.9;

  vec3 shadowTint = vec3(0.68, 0.74, 0.84);
  vec3 lit = mix(albedo * shadowTint, albedo * 1.08, diff);
  lit += sssTint * sss * uCrystalSSS * 0.48;
  lit += uBrineColor * fresnel * (0.20 + 0.45 * brineMask);
  lit += vec3(1.0, 0.97, 0.92) * (brineSpec + sparkle);

  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
