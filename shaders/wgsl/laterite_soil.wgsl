// WGSL WebGPU mirror for Laterite Soil (台地紅土)
struct Uniforms {
  soil_scale: f32,
  crack_intensity: f32,
  pebble_density: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  red_earth_color: vec4<f32>,
  dry_clay_color: vec4<f32>,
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

fn worley_f1_f2(p: vec2<f32>) -> vec2<f32> {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  for (var j: i32 = -1; j <= 1; j++) {
    for (var i: i32 = -1; i <= 1; i++) {
      let g = vec2<f32>(f32(i), f32(j));
      let r = g + hash22(n + g) * 0.92 - f;
      let d = dot(r, r);
      if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
    }
  }
  return vec2<f32>(sqrt(f1), sqrt(f2));
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let l = normalize(u.light_dir.xyz);

  let crack_c = worley_f1_f2(in.uv * u.soil_scale * 1.6);
  let cracks = (1.0 - smoothstep(0.0, 0.08, crack_c.y - crack_c.x)) * u.crack_intensity;
  let pebbles = worley_f1_f2(in.uv * u.soil_scale * 5.2);
  let pebble_mask = smoothstep(0.28, 0.16, pebbles.x) * u.pebble_density;

  var earth = mix(u.red_earth_color.rgb, u.dry_clay_color.rgb, fract(in.uv.y * u.soil_scale) * 0.65);
  earth = mix(earth, vec3<f32>(0.42, 0.34, 0.28), pebble_mask * 0.7);
  earth = mix(earth, u.red_earth_color.rgb * 0.35, cracks);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(earth * vec3<f32>(0.54, 0.38, 0.36), earth * 1.12, mix(ndotl, stepped, 0.72));
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
