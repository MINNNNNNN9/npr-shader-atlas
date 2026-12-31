// Stylized Fake Subsurface Scattering (Fake SSS) Lighting Module
// Combines wrapped diffuse lighting, view-dependent back-lit translucency, and rim thickness glow.

float wrappedDiffuse(vec3 normal, vec3 lightDir, float wrap) {
  float ndotl = dot(normalize(normal), normalize(lightDir));
  return clamp((ndotl + wrap) / (1.0 + wrap), 0.0, 1.0);
}

float fakeSSS(
  vec3 normal,
  vec3 lightDir,
  vec3 viewDir,
  float distortion,
  float power,
  float thickness
) {
  vec3 N = normalize(normal);
  vec3 L = normalize(lightDir);
  vec3 V = normalize(viewDir);

  vec3 halfBack = normalize(L + N * distortion);
  float backDot = pow(clamp(dot(V, -halfBack), 0.0, 1.0), max(1.0, power));
  float rimScatter = pow(1.0 - max(dot(N, V), 0.0), 2.6) * (0.35 + 0.65 * max(dot(N, L), 0.0));
  return clamp((backDot + rimScatter * 0.55) * thickness, 0.0, 1.5);
}
