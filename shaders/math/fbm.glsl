// Fractal Brownian Motion, Ridged Multifractal, and Domain Warping
float fbmPerlin(vec2 p, int octaves) {
  float value = 0.0;
  float amp = 0.5;
  mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 6; i++) {
    if (i >= octaves) break;
    value += amp * perlin2D(p);
    p = rot * p * 2.02 + vec2(17.1, 31.7);
    amp *= 0.5;
  }
  return value;
}

float ridgedFbm(vec2 p, int octaves) {
  float value = 0.0;
  float amp = 0.5;
  float weight = 1.0;
  mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 6; i++) {
    if (i >= octaves) break;
    float signal = 1.0 - abs(simplex2D(p) * 2.0 - 1.0);
    signal *= signal * weight;
    weight = clamp(signal * 1.8, 0.0, 1.0);
    value += signal * amp;
    p = rot * p * 2.05 + vec2(9.2, 13.4);
    amp *= 0.5;
  }
  return clamp(value, 0.0, 1.0);
}

float domainWarpFbm(vec2 p, float strength) {
  vec2 q = vec2(
    fbmPerlin(p + vec2(0.0, 0.0), 4),
    fbmPerlin(p + vec2(5.2, 1.3), 4)
  );
  vec2 r = vec2(
    fbmPerlin(p + 3.5 * q + vec2(1.7, 9.2), 4),
    fbmPerlin(p + 3.5 * q + vec2(8.3, 2.8), 4)
  );
  return fbmPerlin(p + strength * r, 4);
}
