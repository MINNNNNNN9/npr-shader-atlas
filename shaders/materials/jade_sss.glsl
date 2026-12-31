#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uVeinScale;
uniform float uTranslucency;
uniform float uWrapLight;
uniform float uSpecGloss;
uniform vec3 uJadeColor;
uniform vec3 uGlowColor;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/worley.glsl"
#include "math/fbm.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Internal nephrite jade mineral veins & cloudy inclusions
  float veins = domainWarpFbm(vUv * uVeinScale, 1.25);
  float cloud = fbmPerlin(vUv * uVeinScale * 2.2 + vec2(3.1, 1.9), 4);
  vec3 jadeAlbedo = mix(uJadeColor * 0.72, uJadeColor * 1.16, veins * 0.7 + cloud * 0.3);

  // Wrapped diffuse lighting for soft waxy translucency
  float wrapNdotL = clamp((dot(N, L) + uWrapLight) / (1.0 + uWrapLight), 0.0, 1.0);
  vec3 diffuse = jadeAlbedo * mix(0.38, 1.12, wrapNdotL);

  // Fake subsurface scattering (back-lit transmission + thin-rim glow)
  vec3 backLightDir = normalize(-L + N * 0.45);
  float backScatter = pow(clamp(dot(V, backLightDir), 0.0, 1.0), 3.0);
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.8);
  vec3 sss = uGlowColor * (backScatter * 0.85 + fresnel * 0.48) * uTranslucency * (0.65 + veins * 0.55);

  // Waxy jade specular highlight
  vec3 H = normalize(L + V);
  float spec = pow(max(dot(N, H), 0.0), mix(16.0, 96.0, uSpecGloss));
  vec3 specular = vec3(0.88, 0.98, 0.92) * smoothstep(0.28, 0.62, spec) * (0.28 + uSpecGloss * 0.35);

  fragColor = vec4(clamp(diffuse + sss + specular, 0.0, 1.0), 1.0);
}
