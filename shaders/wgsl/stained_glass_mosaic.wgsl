// WGSL mirror of shaders/materials/stained_glass_mosaic.glsl (Stained Glass Mosaic)

struct Uniforms {
  time: f32,
  cell_scale: f32,
  lead_width: f32,
  glass_ripple: f32,
  backlight_glow: f32,
  glass_primary: vec3<f32>,
  glass_accent: vec3<f32>,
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

fn worley_cell(p: vec2<f32>) -> vec3<f32> {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  var id: f32 = 0.0;
  for (var y: i32 = -1; y <= 1; y = y + 1) {
    for (var x: i32 = -1; x <= 1; x = x + 1) {
      let g = vec2<f32>(f32(x), f32(y));
      let o = hash22(n + g) * 0.92;
      let d = length(g + o - f);
      if (d < f1) {
        f2 = f1;
        f1 = d;
        id = hash21(n + g);
      } else if (d < f2) {
        f2 = d;
      }
    }
  }
  return vec3<f32>(f1, f2, id);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let cell = worley_cell(in.uv * u.cell_scale);
  let lead_mask = 1.0 - smoothstep(u.lead_width * 0.6, u.lead_width, cell.y - cell.x);

  let ripple = fbm(in.uv * u.cell_scale * 2.4 + vec2<f32>(cell.z * 11.3, cell.z * 5.7));
  let jewel_a = mix(u.glass_primary, u.glass_accent, smoothstep(0.15, 0.85, fract(cell.z * 3.17)));
  let jewel_b = mix(u.glass_accent, vec3<f32>(0.95, 0.78, 0.34), fract(cell.z * 7.41));
  let pane_col = mix(jewel_a, jewel_b, step(0.62, cell.z)) * (0.82 + 0.36 * mix(0.5, ripple, u.glass_ripple));

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let backlit = pow(clamp(dot(V, -L) * 0.5 + 0.5, 0.0, 1.0), 2.0) * u.backlight_glow;
  let perturbed_n = normalize(N + vec3<f32>((ripple - 0.5) * 0.24 * u.glass_ripple, (cell.x - 0.5) * 0.12, 0.0));
  let H = normalize(L + V);
  let spec = pow(max(dot(perturbed_n, H), 0.0), 56.0);

  let glass_lit = pane_col * (0.42 + 0.65 * ndotl + backlit * 0.75) + vec3<f32>(1.0, 0.98, 0.94) * spec * 0.72;
  let lead_col = vec3<f32>(0.09, 0.10, 0.13) * (0.65 + 0.35 * ndotl);

  let final_col = mix(glass_lit, lead_col, lead_mask);
  return vec4<f32>(clamp(final_col, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
