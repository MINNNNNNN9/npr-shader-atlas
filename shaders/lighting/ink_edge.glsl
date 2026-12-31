// View-space silhouette ink edge with hand-drawn noise jitter
float inkEdgeFactor(vec3 normal, vec3 viewDir, vec2 uv, float thickness, float jitter) {
  float ndotv = clamp(dot(normalize(normal), normalize(viewDir)), 0.0, 1.0);
  float wobble = (perlin2D(uv * 24.0) - 0.5) * jitter;
  float threshold = clamp(thickness + wobble, 0.05, 0.75);
  return 1.0 - smoothstep(threshold - 0.06, threshold + 0.06, ndotv);
}
