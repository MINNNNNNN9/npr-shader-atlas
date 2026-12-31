// WGSL WebGPU mirror for Domain Warping Lab (域扭曲流場)
struct Uniforms {
  time: f32,
  flow_scale: f32,
  warp_strength: f32,
  flow_speed: f32,
  contrast: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  light_dir: vec4<f32>,
  deep_ink: vec4<f32>,
  mist_highlight: vec4<f32>,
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

fn fbm(p_in: vec2<f32>) -> f32 {
  var p = p_in;
  var v: f32 = 0.0;
  var a: f32 = 0.5;
  for (var i: i32 = 0; i < 4; i++) {
    v += a * perlin2d(p);
    p = p * 2.02 + vec2<f32>(17.1, 31.7);
    a *= 0.5;
  }
  return v;
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let p = in.uv * u.flow_scale + vec2<f32>(u.time * 0.08 * u.flow_speed, -u.time * 0.05 * u.flow_speed);
  let q = vec2<f32>(fbm(p), fbm(p + vec2<f32>(5.2, 1.3)));
  let r = vec2<f32>(fbm(p + 3.5 * q + vec2<f32>(1.7, 9.2)), fbm(p + 3.5 * q + vec2<f32>(8.3, 2.8)));
  let w = pow(clamp(fbm(p + u.warp_strength * r), 0.0, 1.0), u.contrast);
  let col = mix(u.deep_ink.rgb, u.mist_highlight.rgb, w);
  let shade = 0.78 + 0.22 * (dot(normalize(in.normal), normalize(u.light_dir.xyz)) * 0.5 + 0.5);
  return vec4<f32>(clamp(col * shade, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
