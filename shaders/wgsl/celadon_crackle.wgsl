// WGSL WebGPU mirror for Celadon Crackle Glaze (青瓷冰裂釉)
struct Uniforms {
  crackle_scale: f32,
  crackle_width: f32,
  glaze_gloss: f32,
  pooling_depth: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  celadon_color: vec4<f32>,
  crackle_ink: vec4<f32>,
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

fn worley_edge(p: vec2<f32>) -> f32 {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  for (var j: i32 = -1; j <= 1; j++) {
    for (var i: i32 = -1; i <= 1; i++) {
      let g = vec2<f32>(f32(i), f32(j));
      let r = g + hash22(n + g) * 0.88 - f;
      let d = dot(r, r);
      if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
    }
  }
  return sqrt(f2) - sqrt(f1);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);

  let c1 = 1.0 - smoothstep(0.0, u.crackle_width, worley_edge(in.uv * u.crackle_scale));
  let c2 = (1.0 - smoothstep(0.0, u.crackle_width * 0.65, worley_edge(in.uv * u.crackle_scale * 2.3 + vec2<f32>(3.7, 1.4)))) * 0.55;
  let crackle = clamp(c1 + c2, 0.0, 1.0);

  let pool = (1.0 - in.uv.y) * 0.65 * u.pooling_depth;
  var glaze = mix(u.celadon_color.rgb * 1.12, u.celadon_color.rgb * 0.72, pool);
  glaze = mix(glaze, u.crackle_ink.rgb, crackle * 0.78);

  let up = select(vec3<f32>(1.0, 0.0, 0.0), vec3<f32>(0.0, 1.0, 0.0), abs(v.y) < 0.99);
  let right = normalize(cross(up, v));
  let cam_up = cross(v, right);
  let p = vec2<f32>(dot(n, right), dot(n, cam_up));
  let radial = clamp(1.0 - dot(p, p), 0.0, 1.0);
  let key_spot = exp(-dot(p - vec2<f32>(-0.32, 0.38), p - vec2<f32>(-0.32, 0.38)) * mix(6.0, 26.0, u.glaze_gloss));
  let lit = glaze * mix(0.46, 1.15, sqrt(radial)) + vec3<f32>(0.92, 0.99, 0.96) * key_spot * 0.72;
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
