// WGSL WebGPU mirror for Woodblock Print (木刻版畫)
struct Uniforms {
  hatch_density: f32,
  line_thickness: f32,
  carve_roughness: f32,
  edge_weight: f32,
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

fn cross_hatch(uv: vec2<f32>, lum: f32, density: f32, thickness: f32) -> f32 {
  let line_a = smoothstep(thickness, thickness + 0.15, abs(sin((uv.x + uv.y) * density * 6.28318)));
  let line_b = smoothstep(thickness, thickness + 0.15, abs(sin((uv.x - uv.y) * density * 6.28318)));
  let line_c = smoothstep(thickness, thickness + 0.15, abs(sin((uv.y * 1.35 + uv.x * 0.2) * density * 6.28318)));
  var h: f32 = 1.0;
  if (lum < 0.72) { h *= mix(line_a, 1.0, smoothstep(0.45, 0.72, lum)); }
  if (lum < 0.48) { h *= mix(line_b, 1.0, smoothstep(0.24, 0.48, lum)); }
  if (lum < 0.26) { h *= mix(line_c, 1.0, smoothstep(0.08, 0.26, lum)); }
  return clamp(h, 0.0, 1.0);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let hatch = cross_hatch(in.uv, ndotl, u.hatch_density, u.line_thickness);
  let ndotv = clamp(dot(n, v), 0.0, 1.0);
  let rim_ink = 1.0 - smoothstep(u.edge_weight - 0.06, u.edge_weight + 0.06, ndotv);

  let ink_mask = clamp((1.0 - hatch) + rim_ink, 0.0, 1.0);
  let final_color = mix(u.paper_color.rgb, u.ink_color.rgb, ink_mask);
  return vec4<f32>(clamp(final_color, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
