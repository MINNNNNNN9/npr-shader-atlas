// WGSL mirror of shaders/materials/noise_curl_lab.glsl (Curl Noise Flow Lab)

struct Uniforms {
  time: f32,
  field_scale: f32,
  vorticity: f32,
  flow_speed: f32,
  streamlines: f32,
  base_field_color: vec3<f32>,
  eddy_glow_color: vec3<f32>,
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

fn curl_noise(p: vec2<f32>, eps: f32) -> vec2<f32> {
  let a = (fbm(p + vec2<f32>(0.0, eps)) - fbm(p - vec2<f32>(0.0, eps))) / (2.0 * eps);
  let b = (fbm(p + vec2<f32>(eps, 0.0)) - fbm(p - vec2<f32>(eps, 0.0))) / (2.0 * eps);
  return vec2<f32>(a, -b);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let p = in.uv * u.field_scale + vec2<f32>(u.time * 0.14 * u.flow_speed, -u.time * 0.09 * u.flow_speed);
  let vel1 = curl_noise(p, 0.045);
  let advected = p + vel1 * (0.28 * u.vorticity);
  let vel2 = curl_noise(advected, 0.045);

  let speed = clamp(length(vel2) * 0.72, 0.0, 1.0);
  let potential = fbm(advected * 1.15);

  let band_freq = max(2.0, u.streamlines);
  let contour = abs(fract(potential * band_freq + speed * 0.6) - 0.5);
  let lines = 1.0 - smoothstep(0.03, 0.11, contour);

  var flow_col = mix(u.base_field_color, u.eddy_glow_color, smoothstep(0.12, 0.88, speed));
  flow_col = flow_col + u.eddy_glow_color * lines * 0.42;

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  let lit = flow_col * (0.62 + 0.46 * ndotl) + u.eddy_glow_color * fresnel * 0.24;

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
