// WGSL WebGPU mirror for FBM / Ridged Fractal Lab (FBM 分形地形)
struct Uniforms {
  time: f32,
  base_freq: f32,
  octaves: f32,
  ridged_mix: f32,
  contour_steps: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  light_dir: vec4<f32>,
  valley_color: vec4<f32>,
  peak_color: vec4<f32>,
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
  var p = in.uv * u.base_freq + vec2<f32>(u.time * 0.03, 0.0);
  var fbm_val: f32 = 0.0;
  var ridge_val: f32 = 0.0;
  var amp: f32 = 0.5;
  let oct_count = i32(clamp(floor(u.octaves + 0.5), 1.0, 6.0));
  for (var i: i32 = 0; i < 6; i++) {
    if (i >= oct_count) { break; }
    let n = perlin2d(p);
    fbm_val += amp * n;
    let s = 1.0 - abs(n * 2.0 - 1.0);
    ridge_val += amp * s * s;
    p = p * 2.03 + vec2<f32>(17.1, 31.7);
    amp *= 0.5;
  }
  let h = mix(fbm_val, ridge_val, u.ridged_mix);
  let stepped = floor(h * u.contour_steps) / max(u.contour_steps - 1.0, 1.0);
  let col = mix(u.valley_color.rgb, u.peak_color.rgb, mix(h, stepped, 0.45));
  let shade = 0.76 + 0.24 * (dot(normalize(in.normal), normalize(u.light_dir.xyz)) * 0.5 + 0.5);
  return vec4<f32>(clamp(col * shade, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
