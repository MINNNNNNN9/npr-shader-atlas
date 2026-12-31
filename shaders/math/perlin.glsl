// 2D Gradient Perlin Noise (quintic interpolation)
vec2 perlinGrad2(vec2 cell) {
  vec2 h = hash22(cell) * 2.0 - 1.0;
  return normalize(h + vec2(1e-5));
}

float perlin2D(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);

  float a = dot(perlinGrad2(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0));
  float b = dot(perlinGrad2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
  float c = dot(perlinGrad2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
  float d = dot(perlinGrad2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));

  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.5 + 0.5;
}
