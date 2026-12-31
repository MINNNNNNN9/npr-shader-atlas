// WGSL mirror of shaders/materials/lacquer_gold.glsl (Gold-Leaf Lacquerware)

struct Uniforms {
  time: f32,
  gold_density: f32,
  vein_scale: f32,
  aniso_gloss: f32,
  cel_bands: f32,
  lacquer_color: vec3<f32>,
  gold_color: vec3<f32>,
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

fn worley_flake(p: vec2<f32>) -> vec2<f32> {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var id: f32 = 0.0;
  for (var y: i32 = -1; y <= 1; y = y + 1) {
    for (var x: i32 = -1; x <= 1; x = x + 1) {
      let g = vec2<f32>(f32(x), f32(y));
      let o = hash22(n + g) * 0.92;
      let d = length(g + o - f);
      if (d < f1) {
        f1 = d;
        id = hash21(n + g);
      }
    }
  }
  return vec2<f32>(f1, id);
}

fn aniso_spec(N: vec3<f32>, T: vec3<f32>, L: vec3<f32>, V: vec3<f32>, shift: f32, exponent: f32) -> f32 {
  let shifted_t = normalize(T + N * shift);
  let H = normalize(L + V);
  let dot_th = dot(shifted_t, H);
  let sin_th = sqrt(max(0.0, 1.0 - dot_th * dot_th));
  let atten = smoothstep(-1.0, 0.0, dot_th);
  return atten * pow(sin_th, max(1.0, exponent));
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let brush = fbm(vec2<f32>(in.uv.x * 42.0, in.uv.y * 6.0));
  let q = vec2<f32>(fbm(in.uv * u.vein_scale), fbm(in.uv * u.vein_scale + vec2<f32>(5.2, 1.3)));
  let warp = fbm(in.uv * u.vein_scale + q * 1.35);
  let vein = 1.0 - smoothstep(0.018, 0.068, abs(warp - 0.52));

  let cell = worley_flake(in.uv * u.gold_density);
  let thresh = mix(0.10, 0.24, clamp(warp, 0.0, 1.0));
  let flakes = (1.0 - smoothstep(thresh - 0.04, thresh, cell.x)) * step(0.45, cell.y);
  let gold_mask = clamp(max(vein * 0.92, flakes), 0.0, 1.0);

  let lacquer_albedo = mix(u.lacquer_color * 0.82, u.lacquer_color * 1.12, brush);
  let gold_albedo = mix(u.gold_color * 0.88, u.gold_color * 1.24, 0.5 + 0.5 * sin(cell.y * 18.0 + u.time * 0.6));
  let albedo = mix(lacquer_albedo, gold_albedo, gold_mask);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let stepped = floor(ndotl * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let diffuse = mix(smoothstep(0.0, 1.0, ndotl), stepped, 0.72);
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);

  let ref_axis = select(vec3<f32>(0.0, 1.0, 0.0), vec3<f32>(1.0, 0.0, 0.0), abs(N.y) > 0.92);
  let T = normalize(cross(ref_axis, N));
  let p_spec = aniso_spec(N, T, L, V, (brush - 0.5) * 0.22, mix(18.0, 96.0, u.aniso_gloss));
  let s_spec = aniso_spec(N, T, L, V, 0.18 + (brush - 0.5) * 0.15, mix(8.0, 38.0, u.aniso_gloss));

  let sheen_col = mix(vec3<f32>(1.0, 0.94, 0.88), u.gold_color * 1.35, gold_mask);
  let lit = mix(albedo * vec3<f32>(0.32, 0.26, 0.34), albedo * 1.12, diffuse)
    + mix(u.lacquer_color * 1.4, u.gold_color, gold_mask) * smoothstep(0.35, 0.75, fresnel) * 0.26
    + sheen_col * (p_spec * (0.48 + gold_mask * 0.42) + s_spec * 0.22) * (0.35 + 0.65 * u.aniso_gloss);

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
