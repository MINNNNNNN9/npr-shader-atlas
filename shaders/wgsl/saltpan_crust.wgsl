// WGSL mirror of shaders/materials/saltpan_crust.glsl (Qigu Saltpan Crust)

struct Uniforms {
  time: f32,
  plate_scale: f32,
  crack_width: f32,
  brine_level: f32,
  crystal_sss: f32,
  salt_color: vec3<f32>,
  brine_color: vec3<f32>,
  camera_pos: vec3<f32>,
  light_dir: vec3<f32>,
};

@group(0) @binding(0) var<uniform> u: Uniforms;

struct VertexOut {
  @builtin(position) clip_pos: vec4<f32>,
  @location(0) world_pos: vec3<f32>,
  @location(1) normal: vec3<f32>,
  @location(2) uv: vec2<f32>,
};

fn hash12(p: vec2<f32>) -> f32 {
  let h = dot(p, vec2<f32>(127.1, 311.7));
  return fract(sin(h) * 43758.5453123);
}

fn hash22(p: vec2<f32>) -> vec2<f32> {
  let q = vec2<f32>(dot(p, vec2<f32>(127.1, 311.7)), dot(p, vec2<f32>(269.5, 183.3)));
  return fract(sin(q) * 43758.5453);
}

fn value_noise(p: vec2<f32>) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let w = f * f * (3.0 - 2.0 * f);
  let a = hash12(i);
  let b = hash12(i + vec2<f32>(1.0, 0.0));
  let c = hash12(i + vec2<f32>(0.0, 1.0));
  let d = hash12(i + vec2<f32>(1.0, 1.0));
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

fn fbm(p_in: vec2<f32>) -> f32 {
  var p = p_in;
  var acc: f32 = 0.0;
  var amp: f32 = 0.5;
  for (var i: i32 = 0; i < 4; i = i + 1) {
    acc = acc + amp * value_noise(p);
    p = p * 2.03 + vec2<f32>(17.1, 31.7);
    amp = amp * 0.5;
  }
  return acc;
}

fn voronoi_edge_2d(p: vec2<f32>, jitter: f32) -> vec3<f32> {
  let n = floor(p);
  let f = fract(p);

  var mg = vec2<f32>(0.0, 0.0);
  var mr = vec2<f32>(0.0, 0.0);
  var md: f32 = 8.0;
  var cell_id: f32 = 0.0;

  for (var j: i32 = -1; j <= 1; j = j + 1) {
    for (var i: i32 = -1; i <= 1; i = i + 1) {
      let g = vec2<f32>(f32(i), f32(j));
      let o = hash22(n + g) * jitter;
      let r = g + o - f;
      let d = dot(r, r);
      if (d < md) {
        md = d;
        mr = r;
        mg = g;
        cell_id = hash12(n + g);
      }
    }
  }

  var edge_dist: f32 = 8.0;
  for (var j: i32 = -1; j <= 1; j = j + 1) {
    for (var i: i32 = -1; i <= 1; i = i + 1) {
      let g = mg + vec2<f32>(f32(i), f32(j));
      let o = hash22(n + g) * jitter;
      let r = g + o - f;
      let diff = r - mr;
      if (dot(diff, diff) > 0.00001) {
        edge_dist = min(edge_dist, dot(0.5 * (mr + r), normalize(diff)));
      }
    }
  }

  return vec3<f32>(edge_dist, sqrt(md), cell_id);
}

fn fake_sss(N: vec3<f32>, L: vec3<f32>, V: vec3<f32>, distortion: f32, power: f32, thickness: f32) -> f32 {
  let half_back = normalize(L + N * distortion);
  let back_dot = pow(clamp(dot(V, -half_back), 0.0, 1.0), max(1.0, power));
  let rim_scatter = pow(1.0 - max(dot(N, V), 0.0), 2.6) * (0.35 + 0.65 * max(dot(N, L), 0.0));
  return clamp((back_dot + rim_scatter * 0.55) * thickness, 0.0, 1.5);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let warp = vec2<f32>(
    fbm(in.uv * u.plate_scale * 0.65),
    fbm(in.uv * u.plate_scale * 0.65 + vec2<f32>(4.7, 9.2))
  ) - vec2<f32>(0.5, 0.5);
  let p = in.uv * u.plate_scale + warp * 0.28;

  let primary_v = voronoi_edge_2d(p, 0.88);
  let micro_v = voronoi_edge_2d(p * 2.7 + vec2<f32>(3.1, 1.9), 0.92);

  let crack_mask = 1.0 - smoothstep(u.crack_width * 0.4, u.crack_width * 1.15, primary_v.x);
  let ridge_mask = smoothstep(u.crack_width * 0.6, u.crack_width * 2.4, primary_v.x) *
                   (1.0 - smoothstep(u.crack_width * 2.4, u.crack_width * 5.2, primary_v.x));
  let micro_grain = fbm(in.uv * u.plate_scale * 6.5);

  let ripple = 0.5 + 0.5 * sin(in.uv.x * 28.0 + u.time * 1.4 + warp.y * 6.0);
  let hollow = smoothstep(1.0 - u.brine_level * 0.65, 1.0, 1.0 - primary_v.y) * u.brine_level * 0.45;
  let brine_mask = clamp(crack_mask * 0.92 + hollow, 0.0, 1.0);

  var crust_tone = u.salt_color * (0.86 + 0.16 * primary_v.z + 0.10 * micro_grain);
  crust_tone = crust_tone + vec3<f32>(0.10, 0.09, 0.08) * ridge_mask;
  crust_tone = mix(crust_tone, crust_tone * 0.90, (1.0 - smoothstep(0.01, 0.06, micro_v.x)) * 0.35);

  let brine_tone = mix(u.brine_color * 0.72, u.brine_color * 1.18, ripple * 0.35 + 0.45);
  let albedo = mix(crust_tone, brine_tone, brine_mask);

  let diff = clamp((dot(N, L) + 0.35) / 1.35, 0.0, 1.0);
  let sss = fake_sss(N, L, V, 0.42, 3.0, (0.45 + 0.95 * ridge_mask) * (1.0 - brine_mask * 0.7));
  let sss_tint = vec3<f32>(1.0, 0.84, 0.70);

  let H = normalize(L + V);
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.2);
  let brine_spec = pow(max(dot(N, H), 0.0), 48.0) * brine_mask * 0.75;
  let sparkle_hash = hash12(floor(in.uv * 180.0 + N.xy * 12.0));
  let sparkle = step(0.975, sparkle_hash) * pow(max(dot(N, H), 0.0), 8.0) * (1.0 - brine_mask) * 0.9;

  let shadow_tint = vec3<f32>(0.68, 0.74, 0.84);
  var lit = mix(albedo * shadow_tint, albedo * 1.08, diff);
  lit = lit + sss_tint * sss * u.crystal_sss * 0.48;
  lit = lit + u.brine_color * fresnel * (0.20 + 0.45 * brine_mask);
  lit = lit + vec3<f32>(1.0, 0.97, 0.92) * (brine_spec + sparkle);

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
