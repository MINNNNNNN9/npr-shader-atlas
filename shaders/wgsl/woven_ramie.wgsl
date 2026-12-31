// WGSL WebGPU mirror for Woven Ramie (苧麻織布)
struct Uniforms {
  weave_density: f32,
  motif_scale: f32,
  fabric_sheen: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  ramie_color: vec4<f32>,
  dye_accent: vec4<f32>,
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
  let l = normalize(u.light_dir.xyz);

  let warp = sin(in.uv.x * u.weave_density * 6.28318) * 0.5 + 0.5;
  let weft = sin(in.uv.y * u.weave_density * 6.28318) * 0.5 + 0.5;
  let thread_h = mix(warp, weft, step(0.0, sin(in.uv.x * u.weave_density * 3.14159) * sin(in.uv.y * u.weave_density * 3.14159)));

  let m_uv = fract(in.uv * u.motif_scale) - vec2<f32>(0.5);
  let diamond = abs(m_uv.x) + abs(m_uv.y);
  let motif_ring = smoothstep(0.36, 0.32, diamond) - smoothstep(0.24, 0.20, diamond);
  let motif_center = smoothstep(0.12, 0.08, diamond);
  let stripe = smoothstep(0.22, 0.26, fract(in.uv.y * 2.0)) * (1.0 - smoothstep(0.74, 0.78, fract(in.uv.y * 2.0)));
  let dye_mask = clamp((motif_ring + motif_center) * stripe, 0.0, 1.0);

  let base_fabric = mix(u.ramie_color.rgb * 0.86, u.ramie_color.rgb * 1.12, thread_h);
  let albedo = mix(base_fabric, u.dye_accent.rgb * (0.85 + thread_h * 0.25), dye_mask * 0.92);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(albedo * vec3<f32>(0.52, 0.46, 0.42), albedo * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
