// WGSL WebGPU mirror for Kuroshio Ocean (黑潮海浪)
struct Uniforms {
  time: f32,
  wave_scale: f32,
  flow_speed: f32,
  foam_threshold: f32,
  cel_bands: f32,
  _pad0: f32,
  _pad1: f32,
  _pad2: f32,
  camera_pos: vec4<f32>,
  light_dir: vec4<f32>,
  deep_color: vec4<f32>,
  shallow_color: vec4<f32>,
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

fn perlin_grad2(cell: vec2<f32>) -> vec2<f32> {
  let h = hash22(cell) * 2.0 - vec2<f32>(1.0);
  return normalize(h + vec2<f32>(1e-5));
}

fn perlin2d(p: vec2<f32>) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let u_fade = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);

  let a = dot(perlin_grad2(i + vec2<f32>(0.0, 0.0)), f - vec2<f32>(0.0, 0.0));
  let b = dot(perlin_grad2(i + vec2<f32>(1.0, 0.0)), f - vec2<f32>(1.0, 0.0));
  let c = dot(perlin_grad2(i + vec2<f32>(0.0, 1.0)), f - vec2<f32>(0.0, 1.0));
  let d = dot(perlin_grad2(i + vec2<f32>(1.0, 1.0)), f - vec2<f32>(1.0, 1.0));

  return mix(mix(a, b, u_fade.x), mix(c, d, u_fade.x), u_fade.y) * 0.5 + 0.5;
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

fn fbm_perlin(p_in: vec2<f32>) -> f32 {
  var p = p_in;
  var value: f32 = 0.0;
  var amp: f32 = 0.5;
  let rot = mat2x2<f32>(0.80, 0.60, -0.60, 0.80);
  for (var i: i32 = 0; i < 4; i++) {
    value += amp * perlin2d(p);
    p = rot * p * 2.02 + vec2<f32>(17.1, 31.7);
    amp *= 0.5;
  }
  return value;
}

fn domain_warp_fbm(p: vec2<f32>, strength: f32) -> f32 {
  let q = vec2<f32>(fbm_perlin(p), fbm_perlin(p + vec2<f32>(5.2, 1.3)));
  let r = vec2<f32>(
    fbm_perlin(p + 3.5 * q + vec2<f32>(1.7, 9.2)),
    fbm_perlin(p + 3.5 * q + vec2<f32>(8.3, 2.8))
  );
  return fbm_perlin(p + strength * r);
}

@fragment
fn fs_main(in: FragmentInput) -> @location(0) vec4<f32> {
  let n = normalize(in.normal);
  let v = normalize(u.camera_pos.xyz - in.world_pos);
  let l = normalize(u.light_dir.xyz);

  let flow_uv = in.uv * u.wave_scale + vec2<f32>(u.time * 0.14 * u.flow_speed, -u.time * 0.08 * u.flow_speed);
  let swell = domain_warp_fbm(flow_uv, 1.35);
  let cell = worley2d(flow_uv * 2.2 - vec2<f32>(u.time * 0.22 * u.flow_speed, u.time * 0.11 * u.flow_speed), 0.9);
  let crest = smoothstep(u.foam_threshold, u.foam_threshold + 0.14, swell + (cell.y - cell.x) * 0.35);

  let fresnel = pow(1.0 - max(dot(n, v), 0.0), 2.6);
  let water_base = mix(u.deep_color.rgb, u.shallow_color.rgb, clamp(swell * 0.85 + fresnel * 0.55, 0.0, 1.0));

  let ndotl = dot(n, l) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let lit = mix(water_base * vec3<f32>(0.42, 0.52, 0.68), water_base * 1.12, mix(ndotl, stepped, 0.72));

  let foam = vec3<f32>(0.92, 0.97, 0.99);
  let final_color = mix(lit, foam, crest * 0.88);
  return vec4<f32>(clamp(final_color, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
