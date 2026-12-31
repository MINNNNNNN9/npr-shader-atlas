// WGSL WebGPU mirror for Sulfur Crystal (硫磺結晶)
struct Uniforms {
  crystal_scale: f32,
  crust_coverage: f32,
  vent_glow: f32,
  cel_bands: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  sulfur_color: vec4<f32>,
  ash_rock_color: vec4<f32>,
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

fn worley2d(p: vec2<f32>) -> vec3<f32> {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  var cid: f32 = 0.0;
  for (var j: i32 = -1; j <= 1; j++) {
    for (var i: i32 = -1; i <= 1; i++) {
      let g = vec2<f32>(f32(i), f32(j));
      let r = g + hash22(n + g) * 0.85 - f;
      let d = dot(r, r);
      if (d < f1) { f2 = f1; f1 = d; cid = hash12(n + g); } else if (d < f2) { f2 = d; }
    }
  }
  return vec3<f32>(sqrt(f1), sqrt(f2), cid);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let l = normalize(u.light_dir.xyz);

  let facets = worley2d(in.uv * u.crystal_scale);
  let crust_mask = smoothstep(1.0 - u.crust_coverage, 1.0 - u.crust_coverage + 0.22, 1.0 - facets.x);
  let crystal = mix(u.sulfur_color.rgb * 0.82, u.sulfur_color.rgb * 1.18, facets.z);
  let albedo = mix(u.ash_rock_color.rgb, crystal, crust_mask);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  var lit = mix(albedo * vec3<f32>(0.48, 0.45, 0.40), albedo * 1.12, mix(ndotl, stepped, 0.72));

  let vent_crack = (1.0 - smoothstep(0.0, 0.08, facets.y - facets.x)) * (1.0 - crust_mask);
  lit += vec3<f32>(1.0, 0.48, 0.14) * vent_crack * u.vent_glow;
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
