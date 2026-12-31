// WGSL mirror of shaders/materials/rice_terrace_water.glsl (Terraced Paddy Water)

struct Uniforms {
  time: f32,
  terrace_steps: f32,
  bund_width: f32,
  ripple_amount: f32,
  cel_bands: f32,
  paddy_sky_color: vec3<f32>,
  bund_grass_color: vec3<f32>,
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

  let hill_slope = in.uv.y + (fbm(in.uv * 2.6) - 0.5) * 0.34;
  let phase = hill_slope * u.terrace_steps;
  let t_frac = fract(phase);
  let t_id = floor(phase);

  let bund_mask = 1.0 - smoothstep(u.bund_width * 0.6, u.bund_width, min(t_frac, 1.0 - t_frac));
  let breeze = sin(in.uv.x * 28.0 + u.time * 1.4 + fbm(in.uv * 9.0) * 4.0) * 0.5 + 0.5;
  let cell_tint = hash21(vec2<f32>(t_id, 7.3));

  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.4);
  let water_deep = mix(u.paddy_sky_color * 0.58, u.paddy_sky_color * 1.08, 0.35 + 0.55 * fresnel + cell_tint * 0.14)
    + vec3<f32>(0.12, 0.16, 0.18) * breeze * u.ripple_amount;
  let bund_albedo = mix(u.bund_grass_color * 0.72, u.bund_grass_color * 1.24, fbm(in.uv * 24.0));
  let albedo = mix(water_deep, bund_albedo, bund_mask);

  let perturbed_n = normalize(N + vec3<f32>((breeze - 0.5) * 0.14 * u.ripple_amount * (1.0 - bund_mask), bund_mask * 0.16, 0.0));
  let ndotl = dot(perturbed_n, L) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let diffuse = mix(smoothstep(0.0, 1.0, ndotl), stepped, 0.72);
  let H = normalize(L + V);
  let glint = pow(max(dot(perturbed_n, H), 0.0), 42.0) * (1.0 - bund_mask);

  let lit = mix(albedo * vec3<f32>(0.36, 0.42, 0.48), albedo * 1.12, diffuse)
    + vec3<f32>(0.95, 0.96, 0.88) * smoothstep(0.35, 0.75, fresnel) * 0.26
    + vec3<f32>(1.0, 0.96, 0.84) * glint * 0.65;
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
