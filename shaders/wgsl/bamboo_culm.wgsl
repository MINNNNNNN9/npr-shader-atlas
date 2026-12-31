// WGSL WebGPU mirror for Bamboo Culm (竹節表皮)
struct Uniforms {
  node_count: f32,
  fiber_density: f32,
  bloom_dust: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  bamboo_color: vec4<f32>,
  node_ring_color: vec4<f32>,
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

  let seg_y = fract(in.uv.y * u.node_count);
  let node_dist = min(seg_y, 1.0 - seg_y);
  let node_ring = 1.0 - smoothstep(0.02, 0.07, node_dist);
  let fibers = sin(in.uv.x * u.fiber_density * 6.28318) * 0.5 + 0.5;
  let frost = smoothstep(0.18, 0.04, node_dist) * u.bloom_dust;

  var culm = mix(u.bamboo_color.rgb * 0.86, u.bamboo_color.rgb * 1.14, fibers * 0.5 + 0.25);
  culm = mix(culm, u.node_ring_color.rgb, node_ring * 0.9);
  culm = mix(culm, vec3<f32>(0.84, 0.90, 0.82), frost * 0.45);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(culm * vec3<f32>(0.38, 0.52, 0.40), culm * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
