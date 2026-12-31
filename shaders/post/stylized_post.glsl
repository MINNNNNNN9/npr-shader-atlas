#version 300 es
precision highp float;

in vec2 vUv;

uniform sampler2D uSceneTex;
uniform vec2 uTexelSize;
uniform float uTime;
uniform float uOutlineStrength;
uniform float uOutlineThreshold;
uniform float uKuwaharaMix;
uniform float uHalftoneMix;
uniform float uBloomStrength;
uniform float uPaperGrain;
uniform float uVignette;
uniform float uSaturation;
uniform float uColorTemp;

#include "math/hash.glsl"

out vec4 fragColor;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// 4-quadrant variance-guided Kuwahara oil-painting filter (radius = 2)
vec3 kuwaharaFilter(vec2 uv, vec2 texel) {
  vec3 mean0 = vec3(0.0); vec3 sq0 = vec3(0.0);
  vec3 mean1 = vec3(0.0); vec3 sq1 = vec3(0.0);
  vec3 mean2 = vec3(0.0); vec3 sq2 = vec3(0.0);
  vec3 mean3 = vec3(0.0); vec3 sq3 = vec3(0.0);

  for (int y = -2; y <= 0; y++) {
    for (int x = -2; x <= 0; x++) {
      vec3 c0 = texture(uSceneTex, uv + vec2(float(x), float(y)) * texel).rgb;
      mean0 += c0; sq0 += c0 * c0;

      vec3 c1 = texture(uSceneTex, uv + vec2(float(x + 2), float(y)) * texel).rgb;
      mean1 += c1; sq1 += c1 * c1;

      vec3 c2 = texture(uSceneTex, uv + vec2(float(x), float(y + 2)) * texel).rgb;
      mean2 += c2; sq2 += c2 * c2;

      vec3 c3 = texture(uSceneTex, uv + vec2(float(x + 2), float(y + 2)) * texel).rgb;
      mean3 += c3; sq3 += c3 * c3;
    }
  }

  float n = 9.0;
  mean0 /= n; sq0 = abs(sq0 / n - mean0 * mean0);
  mean1 /= n; sq1 = abs(sq1 / n - mean1 * mean1);
  mean2 /= n; sq2 = abs(sq2 / n - mean2 * mean2);
  mean3 /= n; sq3 = abs(sq3 / n - mean3 * mean3);

  float v0 = sq0.r + sq0.g + sq0.b;
  float v1 = sq1.r + sq1.g + sq1.b;
  float v2 = sq2.r + sq2.g + sq2.b;
  float v3 = sq3.r + sq3.g + sq3.b;

  vec3 bestMean = mean0;
  float minVar = v0;
  if (v1 < minVar) { minVar = v1; bestMean = mean1; }
  if (v2 < minVar) { minVar = v2; bestMean = mean2; }
  if (v3 < minVar) { bestMean = mean3; }
  return bestMean;
}

void main() {
  vec3 base = texture(uSceneTex, vUv).rgb;
  if (uKuwaharaMix > 0.001) {
    vec3 painted = kuwaharaFilter(vUv, uTexelSize * 1.4);
    base = mix(base, painted, uKuwaharaMix);
  }

  // 3x3 Sobel luminance edge detection for stylized NPR ink outline
  float tl = luma(texture(uSceneTex, vUv + uTexelSize * vec2(-1.0,  1.0)).rgb);
  float t  = luma(texture(uSceneTex, vUv + uTexelSize * vec2( 0.0,  1.0)).rgb);
  float tr = luma(texture(uSceneTex, vUv + uTexelSize * vec2( 1.0,  1.0)).rgb);
  float l  = luma(texture(uSceneTex, vUv + uTexelSize * vec2(-1.0,  0.0)).rgb);
  float r  = luma(texture(uSceneTex, vUv + uTexelSize * vec2( 1.0,  0.0)).rgb);
  float bl = luma(texture(uSceneTex, vUv + uTexelSize * vec2(-1.0, -1.0)).rgb);
  float b  = luma(texture(uSceneTex, vUv + uTexelSize * vec2( 0.0, -1.0)).rgb);
  float br = luma(texture(uSceneTex, vUv + uTexelSize * vec2( 1.0, -1.0)).rgb);

  float gx = -tl - 2.0 * l - bl + tr + 2.0 * r + br;
  float gy = -tl - 2.0 * t - tr + bl + 2.0 * b + br;
  float edge = sqrt(gx * gx + gy * gy);
  float inkMask = smoothstep(uOutlineThreshold, uOutlineThreshold + 0.12, edge) * uOutlineStrength;

  // Soft 9-tap stylized bright-pass Bloom
  if (uBloomStrength > 0.001) {
    vec3 bloomAccum = vec3(0.0);
    float weightSum = 0.0;
    vec2 spread = uTexelSize * 3.5;
    for (int y = -1; y <= 1; y++) {
      for (int x = -1; x <= 1; x++) {
        float w = (x == 0 && y == 0) ? 0.25 : ((x == 0 || y == 0) ? 0.125 : 0.0625);
        vec3 s = texture(uSceneTex, vUv + vec2(float(x), float(y)) * spread).rgb;
        float bright = smoothstep(0.58, 0.95, luma(s));
        bloomAccum += s * bright * w;
        weightSum += w;
      }
    }
    base += (bloomAccum / max(weightSum, 0.001)) * uBloomStrength * 1.15;
  }

  // Saturation & warm-cool color temperature grading
  float gray = luma(base);
  vec3 color = mix(vec3(gray), base, uSaturation);
  if (abs(uColorTemp) > 0.001) {
    vec3 warmTint = vec3(1.12, 1.02, 0.88);
    vec3 coolTint = vec3(0.88, 0.98, 1.14);
    vec3 tempGain = (uColorTemp > 0.0) ? mix(vec3(1.0), warmTint, uColorTemp) : mix(vec3(1.0), coolTint, -uColorTemp);
    color *= tempGain;
  }

  // Rotated Ben-Day / comic halftone dot screen pass
  if (uHalftoneMix > 0.001) {
    vec2 px = vUv / max(uTexelSize, vec2(1e-5));
    float c = 0.819152; // cos(35 deg)
    float s = 0.573576; // sin(35 deg)
    vec2 rotPx = mat2(c, -s, s, c) * px;
    float dotSpacing = 6.5;
    vec2 cellUv = fract(rotPx / dotSpacing) - 0.5;
    float lum = clamp(luma(color), 0.0, 1.0);
    float dotRadius = (1.0 - sqrt(lum)) * 0.48;
    float dotMask = 1.0 - smoothstep(dotRadius - 0.08, dotRadius + 0.08, length(cellUv));
    vec3 printPaper = mix(color, vec3(0.95, 0.92, 0.86), 0.28);
    vec3 halftoneColor = mix(printPaper, vec3(0.08, 0.10, 0.15), dotMask * 0.88);
    color = mix(color, halftoneColor, uHalftoneMix);
  }

  // Subtle hand-crafted paper grain overlay
  float grain = hash12(floor(vUv * 480.0)) - 0.5;
  color += vec3(grain * 0.12 * uPaperGrain);

  // Composite dark indigo-ink Sobel outline
  vec3 inkColor = vec3(0.06, 0.08, 0.12);
  color = mix(color, inkColor, clamp(inkMask, 0.0, 1.0));

  // Kuroshio atmospheric edge vignette
  vec2 centered = vUv * 2.0 - 1.0;
  float dist = dot(centered, centered);
  float vig = 1.0 - smoothstep(0.45, 1.65, dist) * uVignette;
  color *= vig;

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
