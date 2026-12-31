// WGSL mirror of shaders/materials/obsidian_glass.glsl (Volcanic Obsidian)

struct Uniforms {
  time: f32,
  fracture_scale: f32,
  ripple_sharpness: f32,
  glass_gloss: f32,
  sheen_tint: f32,
  obsidian_color: vec3<f32>,
  edge_sheen_color: vec3<f32>,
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
      let o = hash22(n + g) * 0.86;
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
  let cell = worley_f1_f2(in.uv * u.fracture_scale);
  let facet_edge = 1.0 - smoothstep(0.0, 0.08, cell.y - cell.x);
  let ripple = pow(0.5 + 0.5 * sin(cell.x * 26.0), max(1.0, u.ripple_sharpness));

  let perturbed_n = normalize(N + vec3<f32>((ripple - 0.5) * 0.16, (cell.x - 0.5) * 0.14, facet_edge * 0.1));
  let up_ref = select(vec3<f32>(0.0, 1.0, 0.0), vec3<f32>(1.0, 0.0, 0.0), abs(V.y) > 0.98);
  let right = normalize(cross(up_ref, V));
  let up = normalize(cross(V, right));
  let m_uv = vec2<f32>(dot(perturbed_n, right), dot(perturbed_n, up)) * 0.49 + 0.5;

  let key_spec = exp(-dot(m_uv - vec2<f32>(0.34, 0.72), m_uv - vec2<f32>(0.34, 0.72)) * mix(16.0, 68.0, u.glass_gloss));
  let rim = smoothstep(0.28, 0.49, length(m_uv - 0.5));
  let base = mix(u.obsidian_color * 0.78, u.obsidian_color * 1.25, ripple * 0.65 + facet_edge * 0.35);
  let fresnel = pow(1.0 - max(dot(perturbed_n, V), 0.0), 3.0);

  let lit = base * (0.35 + 0.65 * clamp(m_uv.y, 0.0, 1.0))
    + u.edge_sheen_color * (key_spec * 0.85 + rim * 0.25 + (fresnel * 0.55 + facet_edge * 0.28) * u.sheen_tint);
  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
