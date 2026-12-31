// 2D Divergence-Free Curl Noise Module
// Computes incompressible fluid-like velocity fields from the curl of a scalar FBM potential.

vec2 curlNoise2D(vec2 p, float eps) {
  float n1 = fbmPerlin(p + vec2(0.0, eps), 4);
  float n2 = fbmPerlin(p - vec2(0.0, eps), 4);
  float a = (n1 - n2) / (2.0 * eps);

  float n3 = fbmPerlin(p + vec2(eps, 0.0), 4);
  float n4 = fbmPerlin(p - vec2(eps, 0.0), 4);
  float b = (n3 - n4) / (2.0 * eps);

  return vec2(a, -b);
}
