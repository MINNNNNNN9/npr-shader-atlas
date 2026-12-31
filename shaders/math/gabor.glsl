// 2D Oriented Gabor Noise Module
// Sparse-convolution style directional band-pass Gaussian wavelets over a 3x3 cell neighborhood.

float gaborNoise2D(vec2 p, float angle, float carrierFreq, float bandwidth) {
  vec2 dir = vec2(cos(angle), sin(angle));
  vec2 cell = floor(p);
  vec2 frac = fract(p);

  float accum = 0.0;
  float sigma = max(0.35, bandwidth);

  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 g = vec2(float(x), float(y));
      vec2 id = cell + g;
      vec2 rnd = hash22(id);
      vec2 offset = g + rnd - frac;
      float r2 = dot(offset, offset);
      float envelope = exp(-3.14159 * sigma * sigma * r2);
      float phase = 6.28318 * carrierFreq * dot(offset, dir) + rnd.x * 6.28318;
      accum += envelope * cos(phase);
    }
  }

  return clamp(accum * 0.45 + 0.5, 0.0, 1.0);
}
