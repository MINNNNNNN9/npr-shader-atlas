// WGSL WebGPU mirror for Abalone Nacre (貝殼珍珠光)
struct Uniforms {
  swirl_scale: f32,
  iridescence: f32,
  ring_density: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  pearl_base: vec4<f32>,
  rim_accent: vec4<f32>,
};

@group(0) @binding(0)
var<uniform> u: Uniforms;

struct FragmentInput {
  @location(0) world_pos: vec3<f32>,
  @location(1) normal: vec3<f32>,
  @location(2) uv: vec2<f32>,
};

fn spectral_palette(t: f32) -> vec3<f32> {
  let a = vec3<f32>(0.55, 0.58, 0.62);
  let b = vec3<f32>(0.42, 0.38, 0.45);
  let d = vec3<f32>(0.10, 0.38, 0.68);
  return a + b * cos(6.28318 * (vec3<f32>(t) + d));
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let flow = sin(in.uv.x * u.swirl_scale * 4.0) * cos(in.uv.y * u.swirl_scale * 3.0) * 0.5 + 0.5;
  let rings = sin((in.uv.y * u.ring_density + flow * 1.4) * 6.28318) * 0.5 + 0.5;
  let ndotv = clamp(dot(n, v), 0.0, 1.0);

  let irid = spectral_palette(ndotv * 1.15 + flow * 0.85 + rings * 0.18);
  let nacre = mix(u.pearl_base.rgb, irid, u.iridescence) * (0.9 + rings * 0.16);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(nacre * vec3<f32>(0.44, 0.52, 0.64), nacre * 1.12, mix(ndotl, stepped, 0.72));
  let fresnel = pow(1.0 - ndotv, 3.0);
  return vec4<f32>(clamp(lit + u.rim_accent.rgb * smoothstep(0.35, 0.75, fresnel) * 0.55, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
