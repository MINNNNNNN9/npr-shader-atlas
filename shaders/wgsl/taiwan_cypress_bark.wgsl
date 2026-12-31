// WGSL mirror of shaders/materials/taiwan_cypress_bark.glsl (Formosan Cypress Bark)

struct Uniforms {
  time: f32,
  strip_density: f32,
  ridge_depth: f32,
  lichen_amount: f32,
  cel_bands: f32,
  cypress_color: vec3<f32>,
  lichen_color: vec3<f32>,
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

fn ridged_fbm(p_in: vec2<f32>) -> f32 {
  var p = p_in;
  var value: f32 = 0.0;
  var amp: f32 = 0.5;
  for (var i: i32 = 0; i < 4; i = i + 1) {
    let s = 1.0 - abs(value_noise(p) * 2.0 - 1.0);
    value = value + s * s * amp;
    p = p * 2.05 + vec2<f32>(9.2, 13.4);
    amp = amp * 0.5;
  }
  return clamp(value, 0.0, 1.0);
}

fn worley_f1(p: vec2<f32>) -> f32 {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  for (var y: i32 = -1; y <= 1; y = y + 1) {
    for (var x: i32 = -1; x <= 1; x = x + 1) {
      let g = vec2<f32>(f32(x), f32(y));
      let o = hash22(n + g) * 0.9;
      let d = length(g + o - f);
      if (d < f1) { f1 = d; }
    }
  }
  return f1;
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let warp = fbm(vec2<f32>(in.uv.x * u.strip_density * 0.4, in.uv.y * 2.2));
  let bark_uv = vec2<f32>(in.uv.x * u.strip_density + (warp - 0.5) * 1.4, in.uv.y * 2.6);
  let fiber_ridge = ridged_fbm(bark_uv);
  let fine_fiber = fbm(vec2<f32>(bark_uv.x * 3.8, bark_uv.y * 1.2));

  let furrow = smoothstep(0.18, 0.72, fiber_ridge);
  let dark_furrow = u.cypress_color * vec3<f32>(0.42, 0.34, 0.30);
  let warm_strip = mix(u.cypress_color * 0.92, u.cypress_color * 1.28, fine_fiber);
  let bark_albedo = mix(dark_furrow, warm_strip, mix(1.0, furrow, u.ridge_depth));

  let l_cell = worley_f1(in.uv * 11.0 + vec2<f32>(warp * 0.8, warp * 0.8));
  let l_noise = fbm(in.uv * 7.5 + vec2<f32>(3.4, 8.1));
  let up_bias = smoothstep(-0.15, 0.65, N.y) * 0.45 + 0.55;
  let l_mask = smoothstep(0.72 - u.lichen_amount * 0.48, 0.84 - u.lichen_amount * 0.38, l_noise * up_bias + (1.0 - l_cell) * 0.25);

  let albedo = mix(bark_albedo, u.lichen_color * (0.85 + 0.3 * fine_fiber), clamp(l_mask, 0.0, 1.0));
  let perturbed_n = normalize(N + vec3<f32>((furrow - 0.5) * 0.22 * u.ridge_depth, 0.0, (fine_fiber - 0.5) * 0.1));

  let ndotl = dot(perturbed_n, L) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let diffuse = mix(smoothstep(0.0, 1.0, ndotl), stepped, 0.72);
  let fresnel = pow(1.0 - max(dot(perturbed_n, V), 0.0), 3.0);

  let lit = mix(albedo * vec3<f32>(0.38, 0.34, 0.42), albedo * 1.12, diffuse)
    + vec3<f32>(0.95, 0.86, 0.72) * smoothstep(0.35, 0.75, fresnel) * 0.28;
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
