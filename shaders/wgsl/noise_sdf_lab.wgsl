// WGSL mirror of shaders/materials/noise_sdf_lab.glsl (SDF Boolean Lab)

struct Uniforms {
  time: f32,
  tile_scale: f32,
  smooth_k: f32,
  boolean_mix: f32,
  contour_freq: f32,
  inside_color: vec3<f32>,
  outside_color: vec3<f32>,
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

fn sd_circle(p: vec2<f32>, r: f32) -> f32 {
  return length(p) - r;
}

fn sd_rounded_box(p: vec2<f32>, b: vec2<f32>, r: f32) -> f32 {
  let q = abs(p) - b + vec2<f32>(r, r);
  return length(max(q, vec2<f32>(0.0, 0.0))) + min(max(q.x, q.y), 0.0) - r;
}

fn sd_hexagon(p: vec2<f32>, r: f32) -> f32 {
  let k = vec3<f32>(-0.866025404, 0.5, 0.577350269);
  var q = abs(p);
  q = q - 2.0 * min(dot(k.xy, q), 0.0) * k.xy;
  q = q - vec2<f32>(clamp(q.x, -k.z * r, k.z * r), r);
  return length(q) * sign(q.y);
}

fn op_smooth_union(d1: f32, d2: f32, k: f32) -> f32 {
  let h = clamp(0.5 + 0.5 * (d2 - d1) / max(k, 0.0001), 0.0, 1.0);
  return mix(d2, d1, h) - k * h * (1.0 - h);
}

fn op_smooth_sub(d1: f32, d2: f32, k: f32) -> f32 {
  let h = clamp(0.5 - 0.5 * (d2 + d1) / max(k, 0.0001), 0.0, 1.0);
  return mix(d2, -d1, h) + k * h * (1.0 - h);
}

fn op_smooth_inter(d1: f32, d2: f32, k: f32) -> f32 {
  let h = clamp(0.5 - 0.5 * (d2 - d1) / max(k, 0.0001), 0.0, 1.0);
  return mix(d2, d1, h) + k * h * (1.0 - h);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let p = (fract(in.uv * u.tile_scale) - 0.5) * 2.0;
  let orbit_a = vec2<f32>(cos(u.time * 0.75), sin(u.time * 0.75)) * 0.28;
  let orbit_b = vec2<f32>(cos(-u.time * 0.6 + 1.5), sin(-u.time * 0.6 + 1.5)) * 0.26;

  let d_hex = sd_hexagon(p, 0.42);
  let d_box = sd_rounded_box(p - orbit_a, vec2<f32>(0.28, 0.22), 0.06);
  let d_cir = sd_circle(p - orbit_b, 0.24);

  let d_union = op_smooth_union(d_hex, d_box, u.smooth_k);
  let d_sub = op_smooth_sub(d_cir, d_union, u.smooth_k * 0.8);
  let d_inter = op_smooth_inter(d_hex, d_box, u.smooth_k);
  let d = mix(d_sub, d_inter, u.boolean_mix);

  var base_col = select(u.outside_color, u.inside_color, d < 0.0);
  base_col = base_col * (1.0 - exp(-5.0 * abs(d)));
  let rings = 0.82 + 0.18 * cos(d * u.contour_freq * 12.0);
  base_col = base_col * rings;

  let border = 1.0 - smoothstep(0.0, 0.032, abs(d));
  base_col = mix(base_col, vec3<f32>(0.96, 0.98, 1.0), border);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  let lit = base_col * (0.68 + 0.38 * ndotl) + vec3<f32>(0.45, 0.85, 1.0) * fresnel * 0.18;

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
