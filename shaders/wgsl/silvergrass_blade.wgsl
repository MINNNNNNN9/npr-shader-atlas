// WGSL WebGPU mirror for Silvergrass Blade (芒草葉脈)
struct Uniforms {
  time: f32,
  vein_count: f32,
  wind_sway: f32,
  plume_glow: f32,
  cel_bands: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  blade_color: vec4<f32>,
  plume_color: vec4<f32>,
};

@group(0) @binding(0)
var<uniform> u: Uniforms;

struct FragmentInput {
  @location(0) world_pos: vec3<f32>,
  @location(1) normal: vec3<f32>,
  @location(2) uv: vec2<f32>,
};

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let sway = sin(in.uv.y * 5.0 + u.time * 1.4 * u.wind_sway) * 0.08 * u.wind_sway;
  let blade_uv = vec2<f32>(in.uv.x + sway, in.uv.y);

  let veins = sin(blade_uv.x * u.vein_count * 6.28318) * 0.5 + 0.5;
  let tip_mask = smoothstep(0.35, 0.85, blade_uv.y);
  let leaf = mix(u.blade_color.rgb * 0.82, u.blade_color.rgb * 1.15, veins);
  let albedo = mix(leaf, u.plume_color.rgb, tip_mask);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(albedo * vec3<f32>(0.46, 0.48, 0.36), albedo * 1.12, mix(ndotl, stepped, 0.72));
  let back_glow = pow(clamp(dot(v, -l), 0.0, 1.0), 3.0) * tip_mask * u.plume_glow * 0.45;
  return vec4<f32>(clamp(lit + vec3<f32>(1.0, 0.92, 0.68) * back_glow, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
