// WGSL WebGPU mirror for Mossy Stone (潮濕苔癬)
struct Uniforms {
  moss_coverage: f32,
  moss_scale: f32,
  fuzzy_rim: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  moss_color: vec4<f32>,
  stone_color: vec4<f32>,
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

  let up_mask = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
  let patch_n = perlin2d(in.uv * u.moss_scale) * 0.65 + perlin2d(in.uv * u.moss_scale * 2.2) * 0.35;
  let moss_mask = smoothstep(1.0 - u.moss_coverage, 1.0 - u.moss_coverage + 0.18, up_mask * 0.65 + patch_n * 0.55);

  let albedo = mix(u.stone_color.rgb, u.moss_color.rgb, moss_mask);
  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(albedo * vec3<f32>(0.42, 0.54, 0.48), albedo * 1.12, mix(ndotl, stepped, 0.72));

  let fresnel = pow(1.0 - max(dot(n, v), 0.0), 3.0);
  let rim = vec3<f32>(0.76, 0.94, 0.52) * smoothstep(0.35, 0.75, fresnel) * u.fuzzy_rim * moss_mask;
  return vec4<f32>(clamp(lit + rim, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
