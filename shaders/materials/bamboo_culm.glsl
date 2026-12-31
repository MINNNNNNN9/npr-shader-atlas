#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uNodeCount;
uniform float uFiberDensity;
uniform float uBloomDust;
uniform float uCelBands;
uniform vec3 uBambooColor;
uniform vec3 uNodeRingColor;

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

  // Bamboo internode segments & raised nodal rings
  float segY = fract(vUv.y * uNodeCount);
  float nodeDist = min(segY, 1.0 - segY);
  float nodeRing = 1.0 - smoothstep(0.02, 0.07, nodeDist);
  float nodeShadow = 1.0 - smoothstep(0.05, 0.14, nodeDist);

  // Vertical vascular bundle fibers & subtle waxy white powder near nodes
  float fibers = fbmPerlin(vec2(vUv.x * uFiberDensity, vUv.y * 3.5), 4);
  float frost = smoothstep(0.18, 0.04, nodeDist) * (0.55 + perlin2D(vUv * 18.0) * 0.45) * uBloomDust;

  vec3 culm = mix(uBambooColor * 0.86, uBambooColor * 1.14, fibers);
  culm = mix(culm, uNodeRingColor, nodeRing * 0.9);
  culm *= 1.0 - nodeShadow * 0.16;
  culm = mix(culm, vec3(0.84, 0.90, 0.82), frost * 0.45);

  vec3 perturbedN = normalize(N + vec3((fibers - 0.5) * 0.14, (nodeRing - 0.5) * 0.35, 0.0));
  vec3 lit = applyCelLighting(
    culm,
    perturbedN,
    uLightDir,
    V,
    uCelBands,
    0.36,
    vec3(0.38, 0.52, 0.40),
    vec3(0.86, 0.98, 0.72)
  );

  fragColor = vec4(lit, 1.0);
}
