// WGSL mirror of shaders/materials/intertidal_tidepool.glsl (Intertidal Tidepool)

struct Uniforms {
  time: f32,
  pool_coverage: f32,
  caustic_scale: f32,
  caustic_speed: f32,
  cel_bands: f32,
  pool_water_color: vec3<f32>,
  reef_rock_color: vec3<f32>,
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

fn hash21(p: vec2<f32>) -> f32 {
  let q = fract(p * vec2<f32>(123.34, 456.21));
  let r = q + dot(q, q + 45.32);
  return fract(r.x * r.y);
}

fn hash22(p: vec2<f32>) -> vec2<f32> {
  let q = vec2<f32>(dot(p, vec2<f32>(127.1, 311.7)), dot(p, vec2<f32>(269.5, 183.3)));
  return fract(sin(q) * 43758.5453);
}

fn value_noise(p: vec2<f32>) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let u_f = f * f * (3.0 - 2.0 * f);
  let a = hash21(i);
  let b = hash21(i + vec2<f32>(1.0, 0.0));
  let c = hash21(i + vec2<f32>(0.0, 1.0));
  let d = hash21(i + vec2<f32>(1.0, 1.0));
  return mix(mix(a, b, u_f.x), mix(c, d, u_f.x), u_f.y);
}

fn fbm(p_in: vec2<f32>) -> f32 {
  var p = p_in;
  var value: f32 = 0.0;
  var amp: f32 = 0.5;
  for (var i: i32 = 0; i < 4; i = i + 1) {
    value = value + amp * value_noise(p);
    p = p * 2.02 + vec2<f32>(17.1, 31.7);
    amp = amp * 0.5;
  }
  return value;
}

fn worley_f1_f2(p: vec2<f32>) -> vec2<f32> {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  for (var y: i32 = -1; y <= 1; y = y + 1) {
    for (var x: i32 = -1; x <= 1; x = x + 1) {
      let g = vec2<f32>(f32(x), f32(y));
      let o = hash22(n + g) * 0.9;
      let d = length(g + o - f);
      if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
    }
  }
  return vec2<f32>(f1, f2);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let basin = fbm(in.uv * 4.2);
  let water_mask = 1.0 - smoothstep(u.pool_coverage - 0.06, u.pool_coverage + 0.04, basin);
  let foam_ring = smoothstep(u.pool_coverage - 0.08, u.pool_coverage - 0.01, basin)
                * (1.0 - smoothstep(u.pool_coverage - 0.01, u.pool_coverage + 0.05, basin));

  let drift_a = vec2<f32>(u.time * 0.16 * u.caustic_speed, u.time * 0.11 * u.caustic_speed);
  let drift_b = vec2<f32>(-u.time * 0.12 * u.caustic_speed, u.time * 0.18 * u.caustic_speed);
  let c_a = worley_f1_f2(in.uv * u.caustic_scale + drift_a);
  let c_b = worley_f1_f2(in.uv * u.caustic_scale * 1.35 + drift_b);
  let caustics = clamp(((1.0 - smoothstep(0.0, 0.14, c_a.y - c_a.x)) + (1.0 - smoothstep(0.0, 0.14, c_b.y - c_b.x))) * 0.65, 0.0, 1.0);

  let pebbles = worley_f1_f2(in.uv * 15.0);
  let rock_albedo = mix(u.reef_rock_color * 0.72, u.reef_rock_color * 1.22, smoothstep(0.1, 0.85, pebbles.x));

  let pool_depth = clamp((u.pool_coverage - basin) / max(u.pool_coverage, 0.1), 0.0, 1.0);
  let pool_bed = mix(rock_albedo * 0.78, u.pool_water_color, 0.45 + 0.48 * pool_depth)
    + vec3<f32>(0.75, 0.98, 1.0) * caustics * (0.45 + 0.45 * pool_depth);

  let albedo = mix(mix(rock_albedo, pool_bed, water_mask), vec3<f32>(0.92, 0.97, 0.99), foam_ring * 0.62);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let diffuse = mix(smoothstep(0.0, 1.0, ndotl), stepped, 0.72);
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.2);

  let lit = mix(albedo * vec3<f32>(0.32, 0.38, 0.46), albedo * 1.12, diffuse)
    + vec3<f32>(0.72, 0.94, 1.0) * smoothstep(0.35, 0.75, fresnel) * 0.26
    + vec3<f32>(0.72, 0.92, 1.0) * fresnel * water_mask * 0.48;

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
