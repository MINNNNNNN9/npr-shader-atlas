// Kajiya-Kay Anisotropic Specular Highlight Module
// Computes directional brushed-sheen / strand specular highlights along a shifted tangent.

vec3 computeAnisotropicTangent(vec3 normal, float angleOffset) {
  vec3 refAxis = abs(normal.y) > 0.92 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
  vec3 tangent = normalize(cross(refAxis, normal));
  vec3 bitangent = normalize(cross(normal, tangent));
  return normalize(tangent * cos(angleOffset) + bitangent * sin(angleOffset));
}

float anisotropicSpecular(
  vec3 normal,
  vec3 tangent,
  vec3 lightDir,
  vec3 viewDir,
  float shift,
  float exponent
) {
  vec3 shiftedT = normalize(tangent + normal * shift);
  vec3 halfVec = normalize(normalize(lightDir) + normalize(viewDir));
  float dotTH = dot(shiftedT, halfVec);
  float sinTH = sqrt(max(0.0, 1.0 - dotTH * dotTH));
  float dirAtten = smoothstep(-1.0, 0.0, dotTH);
  return dirAtten * pow(sinTH, max(1.0, exponent));
}
