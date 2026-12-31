// Exact 2-Pass Voronoi Edge Distance & Multi-Metric Worley Noise Module
// Requires: math/hash.glsl

// Distance metric smoothly blended: 0.0 = Euclidean, 0.5 = Manhattan, 1.0 = Chebyshev
float voronoiMetricDist(vec2 r, float metricMix) {
  float euclid = length(r);
  float manhattan = abs(r.x) + abs(r.y);
  float chebyshev = max(abs(r.x), abs(r.y));
  if (metricMix <= 0.5) {
    return mix(euclid, manhattan * 0.72, metricMix * 2.0);
  }
  return mix(manhattan * 0.72, chebyshev, (metricMix - 0.5) * 2.0);
}

// Multi-metric Worley returning vec3(F1, F2 - F1, cellId)
vec3 worleyMetric2D(vec2 p, float jitter, float metricMix) {
  vec2 n = floor(p);
  vec2 f = fract(p);

  float f1 = 8.0;
  float f2 = 8.0;
  float cellId = 0.0;

  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = vec2(float(i), float(j));
      vec2 o = hash22(n + g) * jitter;
      vec2 r = g + o - f;
      float d = voronoiMetricDist(r, metricMix);
      if (d < f1) {
        f2 = f1;
        f1 = d;
        cellId = hash12(n + g);
      } else if (d < f2) {
        f2 = d;
      }
    }
  }
  return vec3(f1, f2 - f1, cellId);
}

// Exact Euclidean distance to Voronoi cell border (2-pass iq algorithm)
// Returns vec3(exactEdgeDist, centerDist, cellId)
vec3 voronoiEdge2D(vec2 p, float jitter) {
  vec2 n = floor(p);
  vec2 f = fract(p);

  vec2 mg = vec2(0.0);
  vec2 mr = vec2(0.0);
  float md = 8.0;
  float cellId = 0.0;

  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = vec2(float(i), float(j));
      vec2 o = hash22(n + g) * jitter;
      vec2 r = g + o - f;
      float d = dot(r, r);
      if (d < md) {
        md = d;
        mr = r;
        mg = g;
        cellId = hash12(n + g);
      }
    }
  }

  float edgeDist = 8.0;
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = mg + vec2(float(i), float(j));
      vec2 o = hash22(n + g) * jitter;
      vec2 r = g + o - f;
      if (dot(mr - r, mr - r) > 0.00001) {
        edgeDist = min(edgeDist, dot(0.5 * (mr + r), normalize(r - mr)));
      }
    }
  }

  return vec3(edgeDist, sqrt(md), cellId);
}
