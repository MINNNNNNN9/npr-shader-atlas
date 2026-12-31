// WGSL WebGPU mirror for Taiwan Jade SSS (豐田玉石)
struct Uniforms {
  vein_scale: f32,
  translucency: f32,
  wrap_light: f32,
  spec_gloss: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  jade_color: vec4<f32>,
  glow_color: vec4<f32>,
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

fn fbm(p_in: vec2<f32>) -> f32 {
  var p = p_in;
  var v: f32 = 0.0;
  var a: f32 = 0.5;
  for (var i: i32 = 0; i < 4; i++) {
    v += a * perlin2d(p);
    p = p * 2.02 + vec2<f32>(17.1, 31.7);
    a *= 0.5;
  }
  return v;
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let veins = fbm(in.uv * u.vein_scale + vec2<f32>(fbm(in.uv * u.vein_scale), 0.0));
  let albedo = mix(u.jade_color.rgb * 0.72, u.jade_color.rgb * 1.16, veins);

  let wrap_ndotl = clamp((dot(n, l) + u.wrap_light) / (1.0 + u.wrap_light), 0.0, 1.0);
  let diffuse = albedo * mix(0.38, 1.12, wrap_ndotl);

  let back_dir = normalize(-l + n * 0.45);
  let back_scatter = pow(clamp(dot(v, back_dir), 0.0, 1.0), 3.0);
  let fresnel = pow(1.0 - max(dot(n, v), 0.0), 2.8);
  let sss = u.glow_color.rgb * (back_scatter * 0.85 + fresnel * 0.48) * u.translucency;

  let h = normalize(l + v);
  let spec = pow(max(dot(n, h), 0.0), mix(16.0, 96.0, u.spec_gloss));
  let specular = vec3<f32>(0.88, 0.98, 0.92) * smoothstep(0.28, 0.62, spec) * (0.28 + u.spec_gloss * 0.35);

  return vec4<f32>(clamp(diffuse + sss + specular, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
