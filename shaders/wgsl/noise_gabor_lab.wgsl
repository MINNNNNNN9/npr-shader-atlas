// WGSL mirror of shaders/materials/noise_gabor_lab.glsl (Gabor Noise Lab)

struct Uniforms {
  time: f32,
  cell_scale: f32,
  orientation: f32,
  carrier_freq: f32,
  bandwidth: f32,
  trough_color: vec3<f32>,
  crest_color: vec3<f32>,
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

fn gabor_noise(p: vec2<f32>, angle: f32, carrier_freq: f32, bandwidth: f32) -> f32 {
  let dir = vec2<f32>(cos(angle), sin(angle));
  let cell = floor(p);
  let frac = fract(p);
  var accum: f32 = 0.0;
  let sigma = max(0.35, bandwidth);

  for (var y: i32 = -1; y <= 1; y = y + 1) {
    for (var x: i32 = -1; x <= 1; x = x + 1) {
      let g = vec2<f32>(f32(x), f32(y));
      let rnd = hash22(cell + g);
      let offset = g + rnd - frac;
      let r2 = dot(offset, offset);
      let envelope = exp(-3.14159 * sigma * sigma * r2);
      let phase = 6.28318 * carrier_freq * dot(offset, dir) + rnd.x * 6.28318;
      accum = accum + envelope * cos(phase);
    }
  }
  return clamp(accum * 0.45 + 0.5, 0.0, 1.0);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let flow = vec2<f32>(cos(u.orientation), sin(u.orientation)) * (u.time * 0.25);
  let g1 = gabor_noise(in.uv * u.cell_scale + flow, u.orientation, u.carrier_freq, u.bandwidth);
  let g2 = gabor_noise(in.uv * u.cell_scale * 1.85 - flow * 0.6, u.orientation + 0.22, u.carrier_freq * 1.2, u.bandwidth * 1.15);
  let field = clamp(g1 * 0.68 + g2 * 0.32, 0.0, 1.0);

  let crest_line = smoothstep(0.68, 0.88, field);
  var base_col = mix(u.trough_color, u.crest_color, smoothstep(0.15, 0.85, field));
  base_col = base_col + u.crest_color * crest_line * 0.28;

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  let lit = base_col * (0.64 + 0.42 * ndotl) + u.crest_color * fresnel * 0.22;

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
