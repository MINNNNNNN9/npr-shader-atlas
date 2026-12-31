// WGSL WebGPU mirror for Wet Mudflat (雨後泥地)
struct Uniforms {
  time: f32,
  puddle_level: f32,
  rain_ripple_speed: f32,
  mud_scale: f32,
  cel_bands: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  mud_color: vec4<f32>,
  sky_reflect_color: vec4<f32>,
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

fn perlin2d(p: vec2<f32>) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let u_fade = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  let a = dot(normalize(hash22(i + vec2<f32>(0.0, 0.0)) * 2.0 - vec2<f32>(1.0)), f);
  let b = dot(normalize(hash22(i + vec2<f32>(1.0, 0.0)) * 2.0 - vec2<f32>(1.0)), f - vec2<f32>(1.0, 0.0));
  let c = dot(normalize(hash22(i + vec2<f32>(0.0, 1.0)) * 2.0 - vec2<f32>(1.0)), f - vec2<f32>(0.0, 1.0));
  let d = dot(normalize(hash22(i + vec2<f32>(1.0, 1.0)) * 2.0 - vec2<f32>(1.0)), f - vec2<f32>(1.0, 1.0));
  return mix(mix(a, b, u_fade.x), mix(c, d, u_fade.x), u_fade.y) * 0.5 + 0.5;
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let height = perlin2d(in.uv * u.mud_scale) * 0.7 + perlin2d(in.uv * u.mud_scale * 2.4) * 0.3;
  let puddle = 1.0 - smoothstep(u.puddle_level - 0.06, u.puddle_level + 0.06, height);
  let base = mix(u.mud_color.rgb, u.mud_color.rgb * 0.46, puddle);

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(base * vec3<f32>(0.42, 0.44, 0.50), base * 1.12, mix(ndotl, stepped, 0.72));

  let fresnel = pow(1.0 - max(dot(n, v), 0.0), 2.2);
  let final_color = mix(lit, u.sky_reflect_color.rgb, puddle * (0.35 + fresnel * 0.55));
  return vec4<f32>(clamp(final_color, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
