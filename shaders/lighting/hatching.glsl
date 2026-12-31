// Stylized 3-tier cross-hatching shadow module
float crossHatchShadow(vec2 uv, float luminance, float density, float thickness) {
  float rotA = (uv.x + uv.y) * density * 6.28318;
  float rotB = (uv.x - uv.y) * density * 6.28318;
  float rotC = (uv.y * 1.35 + uv.x * 0.2) * density * 6.28318;

  float lineA = smoothstep(thickness, thickness + 0.15, abs(sin(rotA)));
  float lineB = smoothstep(thickness, thickness + 0.15, abs(sin(rotB)));
  float lineC = smoothstep(thickness, thickness + 0.15, abs(sin(rotC)));

  float hatch = 1.0;
  if (luminance < 0.72) {
    hatch *= mix(lineA, 1.0, smoothstep(0.45, 0.72, luminance));
  }
  if (luminance < 0.48) {
    hatch *= mix(lineB, 1.0, smoothstep(0.24, 0.48, luminance));
  }
  if (luminance < 0.26) {
    hatch *= mix(lineC, 1.0, smoothstep(0.08, 0.26, luminance));
  }
  return clamp(hatch, 0.0, 1.0);
}
