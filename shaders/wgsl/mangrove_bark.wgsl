// WGSL mirror of shaders/materials/mangrove_bark.glsl (Mangrove Bark)

struct Uniforms {
  time: f32,
  bark_scale: f32,
  fissure_depth: f32,
  tide_line: f32,
  cel_bands: f32,
  bark_color: vec3<f32>,
  salt_crust_color: vec3<f32>,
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

fn hash22(p: vec2<f32>) -> vec2<f32> {
  let q = vec2<f32>(dot(p, vec2<f32>(127.1, 311.7)), dot(p, vec2<f32>(269.5, 183.3)));
  return fract(sin(q) * 43758.5453);
}

fn worley_f1_f2(p: vec2<f32>) -> vec2<f32> {
  let n = floor(p);
  let f = fract(p);
  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  for (var y: i32 = -1; y <= 1; y = y + 1) {
    for (var x: i32 = -1; x <= 1; x = x + 1) {
      let g = vec2<f32>(f32(x), f32(y));
      let o = hash22(n + g) * 0.78;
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

  let bark_uv = vec2<f32>(in.uv.x * u.bark_scale * 2.2, in.uv.y * u.bark_scale * 0.55);
  let cell = worley_f1_f2(bark_uv);
  let fissure = 1.0 - smoothstep(0.0, 0.14, cell.y - cell.x);
  let tide_mask = 1.0 - smoothstep(u.tide_line - 0.08, u.tide_line + 0.08, in.uv.y);
  let salt_band = smoothstep(u.tide_line - 0.06, u.tide_line + 0.02, in.uv.y)
                * (1.0 - smoothstep(u.tide_line + 0.02, u.tide_line + 0.14, in.uv.y));

  let dry_bark = mix(u.bark_color, u.bark_color * 0.34, fissure * u.fissure_depth);
  var base = mix(dry_bark, dry_bark * 0.62, tide_mask * 0.85);
  base = mix(base, u.salt_crust_color, salt_band * 0.75);

  let ndl = max(dot(N, L), 0.0);
  let bands = max(2.0, u.cel_bands);
  let cel = floor(ndl * bands) / (bands - 1.0);
  let rim = pow(1.0 - max(dot(N, V), 0.0), 3.0) * (0.18 + tide_mask * 0.35);

  let lit = base * (0.32 + 0.68 * cel) + vec3<f32>(0.72, 0.82, 0.84) * rim * 0.35;
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
