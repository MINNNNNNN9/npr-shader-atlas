// WGSL WebGPU mirror for Hot Spring Pool (溫泉碧潭)
struct Uniforms {
  time: f32,
  steam_drift: f32,
  mineral_swirl: f32,
  opacity_depth: f32,
  cel_bands: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  spring_color: vec4<f32>,
  sulfur_silt_color: vec4<f32>,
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

  let drift_uv = in.uv * u.mineral_swirl + vec2<f32>(u.time * 0.05 * u.steam_drift, u.time * 0.08 * u.steam_drift);
  let swirl = perlin2d(drift_uv + vec2<f32>(perlin2d(drift_uv * 1.4), 0.0));
  let fresnel = pow(1.0 - max(dot(n, v), 0.0), 2.4);

  var water = mix(u.spring_color.rgb, u.sulfur_silt_color.rgb, smoothstep(0.32, 0.78, swirl * u.opacity_depth));
  water = mix(water, vec3<f32>(0.92, 0.96, 0.97), fresnel * 0.42);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(water * vec3<f32>(0.55, 0.68, 0.74), water * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
