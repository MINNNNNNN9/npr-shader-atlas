// WGSL WebGPU mirror for Columnar Basalt (柱狀玄武岩)
struct Uniforms {
  column_scale: f32,
  crack_width: f32,
  weathering: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  rock_color: vec4<f32>,
  crevice_color: vec4<f32>,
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
  var cell_id: f32 = 0.0;
  for (var j: i32 = -1; j <= 1; j++) {
    for (var i: i32 = -1; i <= 1; i++) {
      let g = vec2<f32>(f32(i), f32(j));
      let o = hash22(n + g) * jitter;
      let r = g + o - f;
      let d = dot(r, r);
      if (d < f1) {
        f2 = f1;
        f1 = d;
        cell_id = hash12(n + g);
      } else if (d < f2) {
        f2 = d;
      }
    }
  }
  return vec3<f32>(sqrt(f1), sqrt(f2), cell_id);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let l = normalize(u.light_dir.xyz);
  let column_uv = vec2<f32>(in.uv.x * u.column_scale, in.uv.y * u.column_scale * 0.38);
  let cell = worley2d(column_uv, 0.65);
  let edge_dist = cell.y - cell.x;
  let crack = 1.0 - smoothstep(0.0, u.crack_width, edge_dist);

  let base = u.rock_color.rgb * (0.84 + cell.z * 0.28);
  let weathered = mix(base, base * vec3<f32>(1.12, 1.05, 0.94), u.weathering * 0.5);
  let albedo = mix(weathered, u.crevice_color.rgb, crack * 0.92);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(albedo * vec3<f32>(0.48, 0.52, 0.62), albedo * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
