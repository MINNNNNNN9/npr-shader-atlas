// WGSL WebGPU mirror for Volcanic Black Sand (火山黑砂)
struct Uniforms {
  ripple_scale: f32,
  sparkle_density: f32,
  wetness: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  sand_color: vec4<f32>,
  wet_sheen_color: vec4<f32>,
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
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let ripple = sin(in.uv.y * u.ripple_scale * 6.28318) * 0.5 + 0.5;
  let grain = hash12(floor(in.uv * 260.0));
  var sand = mix(u.sand_color.rgb * 0.78, u.sand_color.rgb * 1.18, ripple * 0.65 + grain * 0.35);
  sand = mix(sand, sand * 0.6, u.wetness * 0.55);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(sand * vec3<f32>(0.45, 0.48, 0.58), sand * 1.12, mix(ndotl, stepped, 0.72));

  let h = normalize(l + v);
  let spec_align = pow(max(dot(n, h), 0.0), 18.0);
  let glint = step(1.0 - u.sparkle_density * 0.16, hash12(floor(in.uv * 320.0))) * smoothstep(0.15, 0.65, spec_align);
  return vec4<f32>(clamp(lit + u.wet_sheen_color.rgb * glint * 0.95, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
