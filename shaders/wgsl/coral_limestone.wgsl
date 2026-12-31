// WGSL WebGPU mirror for Coral Limestone (珊瑚礁石灰岩)
struct Uniforms {
  pore_scale: f32,
  erosion_depth: f32,
  bleach_amount: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  limestone_color: vec4<f32>,
  cavity_color: vec4<f32>,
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

fn worley_f1(p: vec2<f32>) -> f32 {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  for (var j: i32 = -1; j <= 1; j++) {
    for (var i: i32 = -1; i <= 1; i++) {
      let g = vec2<f32>(f32(i), f32(j));
      let r = g + hash22(n + g) * 0.92 - f;
      f1 = min(f1, dot(r, r));
    }
  }
  return sqrt(f1);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let l = normalize(u.light_dir.xyz);

  let macro_p = worley_f1(in.uv * u.pore_scale);
  let micro_p = worley_f1(in.uv * u.pore_scale * 3.4 + vec2<f32>(4.2, 1.7));
  let cavity = clamp((smoothstep(0.34, 0.12, macro_p) * 0.72 + smoothstep(0.28, 0.09, micro_p) * 0.45) * u.erosion_depth, 0.0, 1.0);

  let sun_bleach = clamp(n.y * 0.5 + 0.5, 0.0, 1.0) * u.bleach_amount;
  var rock = mix(u.limestone_color.rgb, vec3<f32>(0.92, 0.89, 0.82), sun_bleach * 0.7);
  rock = mix(rock, u.cavity_color.rgb, cavity * 0.85);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(rock * vec3<f32>(0.55, 0.50, 0.48), rock * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
