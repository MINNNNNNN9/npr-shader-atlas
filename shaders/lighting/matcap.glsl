// Procedural view-space MatCap projection & stylized glaze lighting
vec2 computeMatcapUv(vec3 normal, vec3 viewDir) {
  vec3 v = normalize(viewDir);
  vec3 up = abs(v.y) < 0.99 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
  vec3 right = normalize(cross(up, v));
  vec3 camUp = cross(v, right);
  vec3 n = normalize(normal);
  return vec2(dot(n, right), dot(n, camUp)) * 0.5 + 0.5;
}

vec3 sampleProceduralMatcap(vec2 mUv, vec3 baseColor, vec3 highlightColor, float gloss) {
  vec2 p = mUv * 2.0 - 1.0;
  float radial = clamp(1.0 - dot(p, p), 0.0, 1.0);
  // Dual studio softbox reflections
  float keySpot = exp(-dot(p - vec2(-0.32, 0.38), p - vec2(-0.32, 0.38)) * mix(6.0, 26.0, gloss));
  float fillSpot = exp(-dot(p - vec2(0.45, -0.25), p - vec2(0.45, -0.25)) * 7.0) * 0.35;
  float rim = pow(1.0 - sqrt(radial), 2.5) * 0.42;

  vec3 shaded = baseColor * mix(0.46, 1.15, sqrt(radial));
  return clamp(shaded + highlightColor * (keySpot * 0.72 + fillSpot + rim * 0.45), 0.0, 1.0);
}
