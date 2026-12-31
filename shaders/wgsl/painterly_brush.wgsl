// WGSL WebGPU mirror for Painterly Brush (手繪筆觸)
struct Uniforms {
  brush_scale: f32,
  stroke_angle: f32,
  canvas_grain: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  warm_pigment: vec4<f32>,
  cool_pigment: vec4<f32>,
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
  let l = normalize(u.light_dir.xyz);

  let c = cos(u.stroke_angle);
  let s = sin(u.stroke_angle);
  let rot = mat2x2<f32>(c, s, -s, c);
  var stroke_uv = rot * (in.uv * u.brush_scale);
  stroke_uv.x *= 3.8;
  let bristle = perlin2d(stroke_uv);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let warped = clamp(ndotl + (bristle - 0.5) * 0.28, 0.0, 1.0);
  let quantized = floor(warped * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);

  var pigment = mix(u.cool_pigment.rgb, u.warm_pigment.rgb, quantized) * (0.9 + bristle * 0.2);
  let weave = (sin(in.uv.x * 260.0) * sin(in.uv.y * 260.0)) * 0.5 + 0.5;
  pigment = mix(pigment, pigment * (0.9 + weave * 0.18), u.canvas_grain);
  return vec4<f32>(clamp(pigment, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
