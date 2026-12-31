#version 300 es
precision highp float;

layout(location = 0) in vec3 aPosition;
layout(location = 1) in vec3 aNormal;
layout(location = 2) in vec2 aUv;

uniform mat4 uModel;
uniform mat4 uView;
uniform mat4 uProjection;
uniform mat3 uNormalMatrix;
uniform float uTime;
uniform float uDisplaceMode;
uniform float uDisplaceAmp;

out vec3 vWorldPos;
out vec3 vNormal;
out vec2 vUv;
out vec3 vLocalPos;

void addGerstnerWave(
  vec2 posXZ,
  vec2 dir,
  float freq,
  float amp,
  float steepness,
  float speed,
  inout vec3 disp,
  inout vec3 tangent,
  inout vec3 bitangent
) {
  vec2 d = normalize(dir);
  float phase = dot(d, posXZ) * freq + uTime * speed;
  float c = cos(phase);
  float s = sin(phase);
  float qa = steepness * amp;

  disp.x += d.x * qa * c;
  disp.y += amp * s;
  disp.z += d.y * qa * c;

  float wa = freq * amp;
  float qwa = steepness * wa;
  tangent += vec3(-d.x * d.x * qwa * s, d.x * wa * c, -d.x * d.y * qwa * s);
  bitangent += vec3(-d.x * d.y * qwa * s, d.y * wa * c, -d.y * d.y * qwa * s);
}

void main() {
  vec3 pos = aPosition;
  vec3 norm = normalize(aNormal);

  if (uDisplaceMode > 0.5 && uDisplaceAmp > 0.001) {
    float a = uDisplaceAmp;

    if (uDisplaceMode < 1.5) {
      // Mode 1: Real 3D Gerstner Ocean Waves (4 layered directional wave trains)
      vec3 disp = vec3(0.0);
      vec3 T = vec3(1.0, 0.0, 0.0);
      vec3 B = vec3(0.0, 0.0, 1.0);

      addGerstnerWave(pos.xz, vec2(1.0, 0.35), 2.35, 0.135 * a, 0.52, 1.65, disp, T, B);
      addGerstnerWave(pos.xz, vec2(0.42, -0.91), 3.60, 0.080 * a, 0.44, 2.10, disp, T, B);
      addGerstnerWave(pos.xz, vec2(-0.78, 0.62), 6.10, 0.036 * a, 0.34, 2.85, disp, T, B);
      addGerstnerWave(pos.xz, vec2(0.24, 0.97), 10.40, 0.016 * a, 0.24, 3.60, disp, T, B);

      if (abs(norm.y) > 0.7) {
        pos += disp;
        norm = normalize(cross(B, T));
      } else {
        pos += norm * (disp.y * 0.55);
      }
    } else if (uDisplaceMode < 2.5) {
      // Mode 2: Gentle Water Surface Ripples & Terrace Pool Shimmer
      vec3 disp = vec3(0.0);
      vec3 T = vec3(1.0, 0.0, 0.0);
      vec3 B = vec3(0.0, 0.0, 1.0);

      addGerstnerWave(pos.xz, vec2(0.85, 0.52), 4.2, 0.036 * a, 0.18, 1.45, disp, T, B);
      addGerstnerWave(pos.xz, vec2(-0.60, 0.80), 6.8, 0.020 * a, 0.16, 1.95, disp, T, B);
      addGerstnerWave(pos.xz, vec2(0.30, -0.95), 9.5, 0.011 * a, 0.10, 2.50, disp, T, B);

      float flatWaterMask = smoothstep(0.82, 0.96, norm.y);
      if (flatWaterMask > 0.01) {
        pos += disp * flatWaterMask;
        norm = normalize(mix(norm, normalize(cross(B, T)), 0.70 * flatWaterMask));
      } else if (abs(norm.y) <= 0.55) {
        pos += norm * (disp.y * 0.35);
      }
    } else if (uDisplaceMode < 3.5) {
      // Mode 3: Hanging Cloth / Textile Wind Billow
      if (abs(norm.z) > 0.7) {
        float pin = smoothstep(1.0, 0.12, aUv.y);
        float w1 = sin(pos.x * 3.2 - uTime * 2.3 + pos.y * 1.1);
        float w2 = sin(pos.x * 6.4 - uTime * 3.6 - pos.y * 2.2) * 0.35;
        float dz = (w1 + w2) * 0.13 * a * pin;
        float dZdx = (cos(pos.x * 3.2 - uTime * 2.3 + pos.y * 1.1) * 3.2 +
                      cos(pos.x * 6.4 - uTime * 3.6 - pos.y * 2.2) * 2.24) * 0.13 * a * pin;
        float dZdy = (cos(pos.x * 3.2 - uTime * 2.3 + pos.y * 1.1) * 1.1 -
                      cos(pos.x * 6.4 - uTime * 3.6 - pos.y * 2.2) * 0.77) * 0.13 * a * pin;
        pos.z += dz;
        norm = normalize(vec3(-dZdx, -dZdy, 1.0));
      } else {
        float sway = sin(uTime * 1.9 + pos.y * 2.2) * 0.09 * a;
        pos.x += sway;
      }
    } else if (uDisplaceMode < 4.5) {
      // Mode 4: Root-Anchored Botanical Wind Sway (Silvergrass Foliage & Bamboo Culms)
      float heightFactor = pow(clamp((pos.y + 0.95) / 1.9, 0.0, 1.0), 1.65);
      float phase = pos.x * 2.1 + pos.z * 1.7;
      float gust = sin(uTime * 1.85 + phase) + 0.42 * sin(uTime * 3.35 - phase * 1.4);
      float crossGust = cos(uTime * 1.45 + phase * 0.85) * 0.45;
      pos.x += gust * 0.16 * a * heightFactor;
      pos.z += crossGust * 0.11 * a * heightFactor;
      pos.y -= abs(gust) * 0.04 * a * heightFactor;
    } else {
      // Mode 5: Procedural 3D Geological Surface Relief
      float r1 = sin(pos.x * 4.5 + pos.z * 3.8) * cos(pos.y * 4.2 - pos.z * 3.1);
      float r2 = sin(pos.x * 9.2 - pos.z * 8.4 + pos.y * 6.0) * 0.35;
      pos += norm * ((r1 + r2) * 0.068 * a);
    }
  }

  vec4 worldPos = uModel * vec4(pos, 1.0);
  vWorldPos = worldPos.xyz;
  vLocalPos = pos;
  vNormal = normalize(uNormalMatrix * norm);
  vUv = aUv;
  gl_Position = uProjection * uView * worldPos;
}
