// WGSL mirror of shaders/materials/watercolor_wash.glsl (Watercolor Wash)

struct Uniforms {
  time: f32,
  wash_scale: f32,
  edge_pooling: f32,
  paper_tooth: f32,
  cel_bands: f32,
  warm_wash_color: vec3<f32>,
  cool_wash_color: vec3<f32>,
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

fn domain_warp(p: vec2<f32>, strength: f32) -> f32 {
  let q = vec2<f32>(fbm(p), fbm(p + vec2<f32>(5.2, 1.3)));
  return fbm(p + q * strength);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let fine_grain = hash21(floor(in.uv * 260.0));
  let tooth = fbm(in.uv * 26.0) * 0.65 + fine_grain * 0.35;
  let paper_base = vec3<f32>(0.95, 0.92, 0.85) * (1.0 - (1.0 - tooth) * 0.14 * u.paper_tooth);

  let wash_a = domain_warp(in.uv * u.wash_scale + vec2<f32>(0.0, u.time * 0.02), 1.25);
  let wash_b = domain_warp(in.uv * u.wash_scale * 1.35 + vec2<f32>(4.7, 2.3), 0.95);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let warped_light = clamp(ndotl + (wash_a - 0.5) * 0.38, 0.0, 1.0);
  let band_pos = warped_light * u.cel_bands;
  let band_frac = fract(band_pos);
  let stepped = floor(band_pos) / max(u.cel_bands - 1.0, 1.0);

  let light_edge = exp(-pow((band_frac - 0.08) * 9.5, 2.0));
  let bloom_edge = 1.0 - smoothstep(0.02, 0.11, abs(wash_b - 0.5));
  let pooling = clamp((light_edge * 0.72 + bloom_edge * 0.58) * u.edge_pooling, 0.0, 1.0);

  let granulation = mix(1.0, 0.78 + 0.38 * tooth, u.paper_tooth);
  let pigment = mix(u.cool_wash_color, u.warm_wash_color, smoothstep(0.18, 0.86, stepped + (wash_b - 0.5) * 0.25));
  let wash_color = mix(pigment, pigment * vec3<f32>(0.62, 0.58, 0.68), pooling);

  let wash_density = clamp(0.45 + 0.42 * wash_a + 0.22 * pooling, 0.0, 0.95) * granulation;
  var color = mix(paper_base, wash_color * paper_base * 1.08, wash_density);

  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  color = mix(color, paper_base, smoothstep(0.55, 0.92, fresnel) * 0.28);

  return vec4<f32>(clamp(color, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
