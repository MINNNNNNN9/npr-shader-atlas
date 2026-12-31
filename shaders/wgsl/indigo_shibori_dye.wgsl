// WGSL mirror of shaders/materials/indigo_shibori_dye.glsl (Indigo Shibori Dye)

struct Uniforms {
  time: f32,
  motif_scale: f32,
  ring_count: f32,
  dye_bleed: f32,
  cel_bands: f32,
  indigo_color: vec3<f32>,
  cloth_color: vec3<f32>,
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

  let weave = 0.5 * (sin(in.uv.x * 165.0) * 0.5 + 0.5) + 0.5 * (sin(in.uv.y * 165.0) * 0.5 + 0.5);
  let tile_uv = fract(in.uv * u.motif_scale) - 0.5;
  let radial = length(tile_uv);
  let bleed = (fbm(in.uv * u.motif_scale * 3.6) - 0.5) * 0.24 * u.dye_bleed;
  let ring_wave = sin((radial + bleed) * u.ring_count * 12.566);
  let resist_mask = smoothstep(-0.18, 0.32, ring_wave) * (1.0 - smoothstep(0.32, 0.52, radial));

  let vat_depth = fbm(in.uv * 4.5 + vec2<f32>(2.3, 6.1));
  let deep_indigo = mix(u.indigo_color * 0.72, u.indigo_color * 1.18, vat_depth);
  let natural_cloth = u.cloth_color * (0.92 + 0.12 * weave);
  let albedo = mix(deep_indigo, natural_cloth, clamp(resist_mask, 0.0, 1.0)) * (0.90 + 0.18 * weave);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let diffuse = mix(smoothstep(0.0, 1.0, ndotl), stepped, 0.72);
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);

  let lit = mix(albedo * vec3<f32>(0.30, 0.34, 0.48), albedo * 1.12, diffuse)
    + mix(u.indigo_color * 1.4, u.cloth_color, 0.55) * smoothstep(0.35, 0.75, fresnel) * 0.34;
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
