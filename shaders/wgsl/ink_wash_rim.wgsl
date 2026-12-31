// WGSL WebGPU mirror for Ink Wash Rim (水墨邊緣)
struct Uniforms {
  ink_thickness: f32,
  dry_brush_jitter: f32,
  wash_contrast: f32,
  paper_fiber: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  ink_color: vec4<f32>,
  paper_color: vec4<f32>,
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
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let wash_n = perlin2d(in.uv * 4.5);
  let ink_wash = pow(clamp(1.0 - smoothstep(0.22, 0.78, ndotl * 0.78 + wash_n * 0.34), 0.0, 1.0), u.wash_contrast);

  let ndotv = clamp(dot(n, v), 0.0, 1.0);
  let wobble = (perlin2d(in.uv * 24.0) - 0.5) * u.dry_brush_jitter;
  let threshold = clamp(u.ink_thickness + wobble, 0.05, 0.75);
  let edge = 1.0 - smoothstep(threshold - 0.06, threshold + 0.06, ndotv);

  let fibers = perlin2d(vec2<f32>(in.uv.x * 28.0, in.uv.y * 8.0));
  let paper = u.paper_color.rgb * (1.0 - (1.0 - fibers) * u.paper_fiber * 0.18);
  let washed = mix(paper, mix(paper, u.ink_color.rgb, 0.78), ink_wash);
  let final_color = mix(washed, u.ink_color.rgb, edge);
  return vec4<f32>(clamp(final_color, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
