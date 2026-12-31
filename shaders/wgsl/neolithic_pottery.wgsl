// WGSL WebGPU mirror for Neolithic Pottery (新石器陶紋)
struct Uniforms {
  cord_density: f32,
  band_count: f32,
  kiln_soot: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  clay_color: vec4<f32>,
  ochre_accent: vec4<f32>,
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

  let diag_a = sin((in.uv.x * 0.8 + in.uv.y * 1.2) * u.cord_density * 6.28318);
  let diag_b = sin((in.uv.x * 1.1 - in.uv.y * 0.7) * u.cord_density * 4.5);
  let cord = smoothstep(-0.2, 0.6, diag_a * 0.65 + diag_b * 0.35);

  let band_y = fract(in.uv.y * u.band_count);
  let zigzag = abs(fract(in.uv.x * u.band_count * 2.0) * 2.0 - 1.0);
  let chevron_band = smoothstep(0.12, 0.22, band_y) * (1.0 - smoothstep(0.32, 0.42, band_y));
  let incised = (1.0 - smoothstep(0.05, 0.14, abs(band_y - (0.22 + zigzag * 0.1)))) * chevron_band;

  var clay = mix(u.clay_color.rgb * 0.84, u.clay_color.rgb * 1.08, cord);
  clay = mix(clay, u.ochre_accent.rgb, chevron_band * 0.65);
  clay = mix(clay, u.clay_color.rgb * 0.45, incised * 0.85);
  clay = mix(clay, vec3<f32>(0.14, 0.12, 0.11), u.kiln_soot * 0.35 * (1.0 - in.uv.y));

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(clay * vec3<f32>(0.48, 0.36, 0.32), clay * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
