// Stylized Cel / Toon Lighting with warm-cool shadow tinting and rim accent
vec3 applyCelLighting(
  vec3 albedo,
  vec3 normal,
  vec3 lightDir,
  vec3 viewDir,
  float bands,
  float rimStrength,
  vec3 shadowTint,
  vec3 rimColor
) {
  float ndotl = dot(normal, normalize(lightDir)) * 0.5 + 0.5;
  float stepped = floor(ndotl * bands) / max(bands - 1.0, 1.0);
  float smoothBand = smoothstep(0.0, 1.0, ndotl);
  float diffuse = mix(smoothBand, stepped, 0.72);

  vec3 litColor = mix(albedo * shadowTint, albedo * 1.12, diffuse);

  vec3 halfVec = normalize(normalize(lightDir) + normalize(viewDir));
  float spec = pow(max(dot(normal, halfVec), 0.0), 28.0);
  float celSpec = smoothstep(0.45, 0.55, spec) * 0.22;

  float fresnel = pow(1.0 - max(dot(normal, normalize(viewDir)), 0.0), 3.0);
  vec3 rim = rimColor * smoothstep(0.35, 0.75, fresnel) * rimStrength;

  return litColor + vec3(celSpec) + rim;
}
