// WGSL mirror of shaders/materials/oil_pastel_crayon.glsl (Oil Pastel Crayon)

struct Uniforms {
  time: f32,
  stroke_scale: f32,
  wax_pressure: f32,
  paper_grain: f32,
  cel_bands: f32,
  pastel_warm: vec3<f32>,
  pastel_cool: vec3<f32>,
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

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let rot_uv = vec2<f32>(
    0.866025 * in.uv.x - 0.5 * in.uv.y,
    0.5 * in.uv.x + 0.866025 * in.uv.y
  );
  let stroke_noise = fbm(vec2<f32>(rot_uv.x * u.stroke_scale * 4.2, rot_uv.y * u.stroke_scale * 0.9));
  let cross_stroke = fbm(vec2<f32>(rot_uv.y * u.stroke_scale * 3.0, rot_uv.x * u.stroke_scale * 1.1) + vec2<f32>(3.1, 7.4));

  let micro_tooth = hash21(floor(in.uv * 320.0));
  let paper_tooth = fbm(in.uv * 34.0) * 0.62 + micro_tooth * 0.38;
  let paper_col = vec3<f32>(0.95, 0.92, 0.84) * (1.0 - (1.0 - paper_tooth) * 0.16 * u.paper_grain);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let jittered = clamp(ndotl + (stroke_noise - 0.5) * 0.28, 0.0, 1.0);
  let stepped = floor(jittered * u.cel_bands) / max(u.cel_bands - 1.0, 1.0);
  let tone = mix(jittered, stepped, 0.68);

  var pigment = mix(u.pastel_cool, u.pastel_warm, smoothstep(0.15, 0.88, tone + (cross_stroke - 0.5) * 0.22));
  pigment = pigment * (0.88 + 0.24 * stroke_noise);

  let wax_signal = stroke_noise * 0.68 + cross_stroke * 0.32 + (u.wax_pressure - 0.5) * 0.55;
  let tooth_thresh = mix(0.22, 0.78, paper_tooth * u.paper_grain);
  let coverage = smoothstep(tooth_thresh - 0.14, tooth_thresh + 0.16, wax_signal);

  var color = mix(paper_col, pigment, clamp(coverage, 0.0, 1.0));
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.8);
  let sketch_edge = smoothstep(0.42, 0.78, fresnel + (stroke_noise - 0.5) * 0.22);
  color = mix(color, u.pastel_cool * 0.42, sketch_edge * 0.58);

  return vec4<f32>(clamp(color, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
