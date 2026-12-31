// WGSL WebGPU mirror for Worley Cellular Lab (Worley 細胞距離場)
struct Uniforms {
  time: f32,
  cell_scale: f32,
  jitter: f32,
  edge_mode: f32,
  cell_id_tint: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  light_dir: vec4<f32>,
  cell_color: vec4<f32>,
  border_color: vec4<f32>,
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

fn hash22(p: vec2<f32>) -> vec2<f32> {
  var p3 = fract(vec3<f32>(p.x, p.y, p.x) * vec3<f32>(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + vec3<f32>(33.33));
  return fract((p3.xx + p3.yz) * p3.zy);
}

fn worley2d(p: vec2<f32>, jitter: f32) -> vec3<f32> {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  var cid: f32 = 0.0;
  for (var j: i32 = -1; j <= 1; j++) {
    for (var i: i32 = -1; i <= 1; i++) {
      let g = vec2<f32>(f32(i), f32(j));
      let r = g + hash22(n + g) * jitter - f;
      let d = dot(r, r);
      if (d < f1) { f2 = f1; f1 = d; cid = hash12(n + g); } else if (d < f2) { f2 = d; }
    }
  }
  return vec3<f32>(sqrt(f1), sqrt(f2), cid);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let w = worley2d(in.uv * u.cell_scale + vec2<f32>(u.time * 0.04, 0.0), u.jitter);
  let edge = 1.0 - smoothstep(0.0, 0.14, w.y - w.x);
  let field = mix(clamp(w.x, 0.0, 1.0), edge, u.edge_mode);
  let col = mix(u.cell_color.rgb * (0.72 + w.z * 0.56 * u.cell_id_tint), u.border_color.rgb, field);
  let shade = 0.78 + 0.22 * (dot(normalize(in.normal), normalize(u.light_dir.xyz)) * 0.5 + 0.5);
  return vec4<f32>(clamp(col * shade, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
