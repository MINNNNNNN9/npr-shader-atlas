// WGSL WebGPU mirror for Shale Strata (頁岩層理)
struct Uniforms {
  strata_freq: f32,
  tilt_angle: f32,
  fracture_depth: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  shale_dark: vec4<f32>,
  shale_warm: vec4<f32>,
};

@group(0) @binding(0)
var<uniform> u: Uniforms;

struct FragmentInput {
  @location(0) world_pos: vec3<f32>,
  @location(1) normal: vec3<f32>,
  @location(2) uv: vec2<f32>,
};

fn hash12(p: vec2<f32>) -> f32 {
  var p3 = fract(vec3<f32>(p.x, p.y, p.x) * 0.1031);
  p3 += dot(p3, p3.yzx + vec3<f32>(33.33));
  return fract((p3.x + p3.y) * p3.z);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let l = normalize(u.light_dir.xyz);

  let c = cos(u.tilt_angle);
  let s = sin(u.tilt_angle);
  let tilted = mat2x2<f32>(c, s, -s, c) * in.uv;

  let layer_coord = tilted.y * u.strata_freq + sin(tilted.x * 8.0) * 0.3;
  let band = fract(layer_coord);
  let layer_id = hash12(vec2<f32>(floor(layer_coord), 1.7));
  let cleavage = 1.0 - smoothstep(0.0, 0.14, min(band, 1.0 - band));

  var rock = mix(u.shale_dark.rgb, u.shale_warm.rgb, layer_id);
  rock *= 1.0 - cleavage * u.fracture_depth * 0.58;

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(rock * vec3<f32>(0.42, 0.46, 0.56), rock * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
