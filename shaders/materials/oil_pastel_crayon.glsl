#version 300 es
precision highp float;

in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vLocalPos;

uniform float uTime;
uniform vec3 uCameraPos;
uniform vec3 uLightDir;

uniform float uStrokeScale;
uniform float uWaxPressure;
uniform float uPaperGrain;
uniform float uCelBands;
uniform vec3 uPastelWarm;
uniform vec3 uPastelCool;

#include "math/hash.glsl"
#include "math/perlin.glsl"
#include "math/simplex.glsl"
#include "math/fbm.glsl"

out vec4 fragColor;

void main() {
  vec3 N = normalize(vNormal);
  vec3 V = normalize(uCameraPos - vWorldPos);
  vec3 L = normalize(uLightDir);

  // Rotated directional crayon wax strokes
  float ca = 0.866025; // cos(30 deg)
  float sa = 0.5;      // sin(30 deg)
  vec2 rotUv = mat2(ca, -sa, sa, ca) * vUv;
  float strokeNoise = fbmPerlin(vec2(rotUv.x * uStrokeScale * 4.2, rotUv.y * uStrokeScale * 0.9), 4);
  float crossStroke = fbmPerlin(vec2(rotUv.y * uStrokeScale * 3.0, rotUv.x * uStrokeScale * 1.1) + vec2(3.1, 7.4), 3);

  // Coarse textured pastel paper tooth (蠟筆跳點漏白紙紋)
  float microTooth = hash12(floor(vUv * 320.0));
  float paperTooth = fbmPerlin(vUv * 34.0, 3) * 0.62 + microTooth * 0.38;
  vec3 paperCol = vec3(0.95, 0.92, 0.84) * (1.0 - (1.0 - paperTooth) * 0.16 * uPaperGrain);

  // Stylized warm/cool pastel shading with jittered cel bands
  float ndotl = dot(N, L) * 0.5 + 0.5;
  float jittered = clamp(ndotl + (strokeNoise - 0.5) * 0.28, 0.0, 1.0);
  float stepped = floor(jittered * uCelBands) / max(uCelBands - 1.0, 1.0);
  float tone = mix(jittered, stepped, 0.68);

  vec3 pastelPigment = mix(uPastelCool, uPastelWarm, smoothstep(0.15, 0.88, tone + (crossStroke - 0.5) * 0.22));
  pastelPigment *= 0.88 + 0.24 * strokeNoise;

  // Wax coverage mask: heavier pressure fills paper valleys, lighter pressure leaves tooth skip-marks
  float waxSignal = strokeNoise * 0.68 + crossStroke * 0.32 + (uWaxPressure - 0.5) * 0.55;
  float toothThreshold = mix(0.22, 0.78, paperTooth * uPaperGrain);
  float coverage = smoothstep(toothThreshold - 0.14, toothThreshold + 0.16, waxSignal);

  vec3 color = mix(paperCol, pastelPigment, clamp(coverage, 0.0, 1.0));

  // Hand-drawn waxy contour accent along grazing silhouette
  float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.8);
  float sketchEdge = smoothstep(0.42, 0.78, fresnel + (strokeNoise - 0.5) * 0.22);
  color = mix(color, uPastelCool * 0.42, sketchEdge * 0.58);

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
