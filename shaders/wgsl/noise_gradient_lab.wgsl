// WGSL WebGPU mirror for Gradient Noise Lab (Perlin / Simplex 噪聲場)
struct Uniforms {
  time: f32,
  frequency: f32,
  simplex_mix: f32,
  contour_lines: f32,
  drift_speed: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  light_dir: vec4<f32>,
  low_color: vec4<f32>,
  high_color: vec4<f32>,
};

@group(0) @binding(0)
var<uniform> u: Uniforms;

struct FragmentInput {
  @location(0) world_pos: vec3<f32>,
  @location(1) normal: vec3<f32>,
  @location(2) uv: vec2<f32>,
};

fn hash22(p: vec2<f32>) -> vec2<f32> {
  var p3 = fract(vec3<f32>(p.x, p.y, p.x) * vec3<f32>(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + vec3<f32>(33.33));
  return fract((p3.xx + p3.yz) * p3.zy);
}

fn perlin2d(p: vec2<f32>) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let u_fade = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  let a = dot(normalize(hash22(i + vec2<f32>(0.0, 0.0)) * 2.0 - vec2<f32>(1.0)), f);
  let b = dot(normalize(hash22(i + vec2<f32>(1.0, 0.0)) * 2.0 - vec2<f32>(1.0)), f - vec2<f32>(1.0, 0.0));
  let c = dot(normalize(hash22(i + vec2<f32>(0.0, 1.0)) * 2.0 - vec2<f32>(1.0)), f - vec2<f32>(0.0, 1.0));
  let d = dot(normalize(hash22(i + vec2<f32>(1.0, 1.0)) * 2.0 - vec2<f32>(1.0)), f - vec2<f32>(1.0, 1.0));
  return mix(mix(a, b, u_fade.x), mix(c, d, u_fade.x), u_fade.y) * 0.5 + 0.5;
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let p = in.uv * u.frequency + vec2<f32>(u.time * 0.12 * u.drift_speed, u.time * 0.06 * u.drift_speed);
  let n = mix(perlin2d(p), perlin2d(p * 1.15 + vec2<f32>(3.7, 1.9)), u.simplex_mix);
  var col = mix(u.low_color.rgb, u.high_color.rgb, smoothstep(0.08, 0.92, n));
  if (u.contour_lines > 0.5) {
    let c = abs(fract(n * u.contour_lines) - 0.5);
    col = mix(col, vec3<f32>(0.96, 0.98, 1.0), (1.0 - smoothstep(0.02, 0.06, c)) * 0.65);
  }
  let shade = 0.78 + 0.22 * (dot(normalize(in.normal), normalize(u.light_dir.xyz)) * 0.5 + 0.5);
  return vec4<f32>(clamp(col * shade, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
