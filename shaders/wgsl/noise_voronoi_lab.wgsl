// WGSL mirror of shaders/materials/noise_voronoi_lab.glsl (Voronoi Edge & Metric Lab)

struct Uniforms {
  time: f32,
  cell_scale: f32,
  jitter: f32,
  metric_mix: f32,
  crack_width: f32,
  cell_color: vec3<f32>,
  crack_color: vec3<f32>,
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

fn voronoi_metric_dist(r: vec2<f32>, metric_mix: f32) -> f32 {
  let euclid = length(r);
  let manhattan = abs(r.x) + abs(r.y);
  let chebyshev = max(abs(r.x), abs(r.y));
  if (metric_mix <= 0.5) {
    return mix(euclid, manhattan * 0.72, metric_mix * 2.0);
  }
  return mix(manhattan * 0.72, chebyshev, (metric_mix - 0.5) * 2.0);
}

fn worley_metric_2d(p: vec2<f32>, jitter: f32, metric_mix: f32) -> vec3<f32> {
  let n = floor(p);
  let f = fract(p);

  var f1: f32 = 8.0;
  var f2: f32 = 8.0;
  var cell_id: f32 = 0.0;

  for (var j: i32 = -1; j <= 1; j = j + 1) {
    for (var i: i32 = -1; i <= 1; i = i + 1) {
      let g = vec2<f32>(f32(i), f32(j));
      let o = hash22(n + g) * jitter;
      let r = g + o - f;
      let d = voronoi_metric_dist(r, metric_mix);
      if (d < f1) {
        f2 = f1;
        f1 = d;
        cell_id = hash12(n + g);
      } else if (d < f2) {
        f2 = d;
      }
    }
  }
  return vec3<f32>(f1, f2 - f1, cell_id);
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

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
  let N = normalize(in.normal);
  let V = normalize(u.camera_pos - in.world_pos);
  let L = normalize(u.light_dir);

  let uv = in.uv * u.cell_scale + vec2<f32>(u.time * 0.08, -u.time * 0.05);
  let exact_v = voronoi_edge_2d(uv, u.jitter);
  let metric_v = worley_metric_2d(uv, u.jitter, u.metric_mix);

  let blend = smoothstep(0.0, 0.35, u.metric_mix);
  let edge_dist = mix(exact_v.x, metric_v.y, blend);
  let cell_id = mix(exact_v.z, metric_v.z, blend);

  let crack_mask = 1.0 - smoothstep(u.crack_width * 0.45, u.crack_width * 1.15, edge_dist);
  let bevel = smoothstep(u.crack_width, u.crack_width + 0.14, edge_dist);
  let isolines = 0.5 + 0.5 * sin(edge_dist * 38.0 - u.time * 1.8);
  let contour = smoothstep(0.84, 0.96, isolines) * (1.0 - crack_mask) * 0.22;

  let cell_tint = u.cell_color * (0.78 + 0.42 * cell_id) * (0.76 + 0.24 * bevel);
  let surface_col = mix(cell_tint + vec3<f32>(contour), u.crack_color, crack_mask);

  let ndotl = dot(N, L) * 0.5 + 0.5;
  let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.0);
  let lit = surface_col * (0.62 + 0.44 * ndotl) + u.crack_color * fresnel * 0.18;

  return vec4<f32>(clamp(lit, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
