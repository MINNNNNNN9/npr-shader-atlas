// WGSL mirror of shaders/materials/painted_terracotta.glsl (Painted Terracotta)

struct Uniforms {
  time: f32,
  band_count: f32,
  pattern_scale: f32,
  burnish_sheen: f32,
  cel_bands: f32,
  terracotta_color: vec3<f32>,
  slip_pigment_color: vec3<f32>,
  camera_pos: vec3<f32>,
  light_dir: vec3<f32>,
};

@group(0) @binding(0) var<uniform> u: Uniforms;

struct VertexOut {
  @builtin(position) clip_pos: vec4<f32>,
  @location(0) world_pos: vec3<f32>,
  @location(1) normal: vec3<f32>,
  @location(2) uv: vec2<f32>,
};

fn hash21(p: vec2<f32>) -> f32 {
  let q = fract(p * vec2<f32>(123.34, 456.21));
  let r = q + dot(q, q + 45.32);
  return fract(r.x * r.y);
}

fn value_noise(p: vec2<f32>) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let u_f = f * f * (3.0 - 2.0 * f);
  let a = hash21(i);
  let b = hash21(i + vec2<f32>(1.0, 0.0));
  let c = hash21(i + vec2<f32>(0.0, 1.0));
  let d = hash21(i + vec2<f32>(1.0, 1.0));
  return mix(mix(a, b, u_f.x), mix(c, d, u_f.x), u_f.y);
}

fn fbm(p_in: vec2<f32>) -> f32 {
  var p = p_in;
  var value: f32 = 0.0;
  var amp: f32 = 0.5;
  for (var i: i32 = 0; i < 4; i = i + 1) {
    value = value + amp * value_noise(p);
    p = p * 2.02 + vec2<f32>(17.1, 31.7);
    amp = amp * 0.5;
  }
  return value;
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let wheel_rings = sin(in.uv.y * 95.0 + fbm(in.uv * 8.0) * 2.4) * 0.5 + 0.5;
  let kiln_blush = fbm(in.uv * 3.2 + vec2<f32>(1.7, 4.3));
  let clay_base = mix(u.terracotta_color * 0.84, u.terracotta_color * 1.18, kiln_blush) * (0.94 + 0.10 * wheel_rings);

  let band_y = fract(in.uv.y * u.band_count);
  let border_lines = smoothstep(0.06, 0.02, abs(band_y - 0.20)) + smoothstep(0.06, 0.02, abs(band_y - 0.80));
  let in_band = step(0.22, band_y) * step(band_y, 0.78);
  let zigzag = abs(fract(in.uv.x * u.pattern_scale) - 0.5) * 2.0;
  let wave_dist = abs((band_y - 0.5) * 3.2 - (zigzag - 0.5) * 1.25);
  let zigzag_line = (1.0 - smoothstep(0.10, 0.22, wave_dist)) * in_band;

  let brush_wear = fbm(in.uv * 18.0);
  let paint_mask = clamp((border_lines + zigzag_line) * smoothstep(0.22, 0.65, brush_wear + 0.25), 0.0, 1.0);
  let albedo = mix(clay_base, u.slip_pigment_color * (0.9 + 0.2 * brush_wear), paint_mask);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let diffuse = mix(smoothstep(0.0, 1.0, ndotl), stepped, 0.72);
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  let H = normalize(L + V);
  let burnish = pow(max(dot(N, H), 0.0), mix(14.0, 48.0, u.burnish_sheen));

  let lit = mix(albedo * vec3<f32>(0.42, 0.30, 0.28), albedo * 1.12, diffuse)
    + vec3<f32>(0.98, 0.82, 0.64) * smoothstep(0.35, 0.75, fresnel) * 0.22
    + vec3<f32>(1.0, 0.90, 0.78) * burnish * u.burnish_sheen * 0.32;

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
