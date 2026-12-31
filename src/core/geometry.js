export function createSphere(radius = 1.0, latBands = 64, lonBands = 64) {
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  for (let lat = 0; lat <= latBands; lat++) {
    const theta = (lat * Math.PI) / latBands;
    const sinT = Math.sin(theta);
    const cosT = Math.cos(theta);

    for (let lon = 0; lon <= lonBands; lon++) {
      const phi = (lon * 2 * Math.PI) / lonBands;
      const nx = Math.cos(phi) * sinT;
      const ny = cosT;
      const nz = Math.sin(phi) * sinT;

      positions.push(radius * nx, radius * ny, radius * nz);
      normals.push(nx, ny, nz);
      uvs.push(1 - lon / lonBands, 1 - lat / latBands);
    }
  }

  for (let lat = 0; lat < latBands; lat++) {
    for (let lon = 0; lon < lonBands; lon++) {
      const first = lat * (lonBands + 1) + lon;
      const second = first + lonBands + 1;
      indices.push(first, second, first + 1);
      indices.push(second, second + 1, first + 1);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createTorus(majorRadius = 0.78, minorRadius = 0.34, radialSegs = 48, tubularSegs = 64) {
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  for (let j = 0; j <= radialSegs; j++) {
    const v = (j / radialSegs) * Math.PI * 2;
    const cosV = Math.cos(v);
    const sinV = Math.sin(v);

    for (let i = 0; i <= tubularSegs; i++) {
      const u = (i / tubularSegs) * Math.PI * 2;
      const cosU = Math.cos(u);
      const sinU = Math.sin(u);

      const x = (majorRadius + minorRadius * cosV) * cosU;
      const y = minorRadius * sinV;
      const z = (majorRadius + minorRadius * cosV) * sinU;

      const nx = cosV * cosU;
      const ny = sinV;
      const nz = cosV * sinU;

      positions.push(x, y, z);
      normals.push(nx, ny, nz);
      uvs.push(i / tubularSegs, j / radialSegs);
    }
  }

  for (let j = 0; j < radialSegs; j++) {
    for (let i = 0; i < tubularSegs; i++) {
      const a = j * (tubularSegs + 1) + i;
      const b = (j + 1) * (tubularSegs + 1) + i;
      indices.push(a, b, a + 1);
      indices.push(b, b + 1, a + 1);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createCube(size = 1.45) {
  const h = size / 2;
  const faces = [
    { n: [0, 0, 1], corners: [[-h, -h, h], [h, -h, h], [h, h, h], [-h, h, h]] },
    { n: [0, 0, -1], corners: [[h, -h, -h], [-h, -h, -h], [-h, h, -h], [h, h, -h]] },
    { n: [0, 1, 0], corners: [[-h, h, h], [h, h, h], [h, h, -h], [-h, h, -h]] },
    { n: [0, -1, 0], corners: [[-h, -h, -h], [h, -h, -h], [h, -h, h], [-h, -h, h]] },
    { n: [1, 0, 0], corners: [[h, -h, h], [h, -h, -h], [h, h, -h], [h, h, h]] },
    { n: [-1, 0, 0], corners: [[-h, -h, -h], [-h, -h, h], [-h, h, h], [-h, h, -h]] },
  ];

  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];
  const faceUvs = [[0, 0], [1, 0], [1, 1], [0, 1]];

  faces.forEach((face, fi) => {
    const base = fi * 4;
    face.corners.forEach((c, ci) => {
      positions.push(c[0], c[1], c[2]);
      normals.push(face.n[0], face.n[1], face.n[2]);
      uvs.push(faceUvs[ci][0], faceUvs[ci][1]);
    });
    indices.push(base, base + 1, base + 2, base, base + 2, base + 3);
  });

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createPlane(size = 2.0, segs = 64) {
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  for (let y = 0; y <= segs; y++) {
    for (let x = 0; x <= segs; x++) {
      const u = x / segs;
      const v = y / segs;
      positions.push((u - 0.5) * size, (v - 0.5) * size, 0);
      normals.push(0, 0, 1);
      uvs.push(u, v);
    }
  }

  for (let y = 0; y < segs; y++) {
    for (let x = 0; x < segs; x++) {
      const a = y * (segs + 1) + x;
      const b = a + segs + 1;
      indices.push(a, a + 1, b);
      indices.push(a + 1, b + 1, b);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createTerrain(size = 2.35, segs = 56) {
  const heightFn = (x, z) => {
    const ridge = Math.sin(x * 2.1 + 0.4) * Math.cos(z * 1.9 - 0.3) * 0.28;
    const hill = Math.exp(-(x * x + z * z) * 0.9) * 0.42;
    const detail = Math.sin(x * 5.2 - z * 4.3) * 0.055;
    return ridge + hill + detail - 0.18;
  };

  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];
  const eps = 0.02;

  for (let j = 0; j <= segs; j++) {
    for (let i = 0; i <= segs; i++) {
      const u = i / segs;
      const v = j / segs;
      const x = (u - 0.5) * size;
      const z = (v - 0.5) * size;
      const y = heightFn(x, z);

      const hL = heightFn(x - eps, z);
      const hR = heightFn(x + eps, z);
      const hD = heightFn(x, z - eps);
      const hU = heightFn(x, z + eps);
      let nx = hL - hR;
      let ny = 2 * eps;
      let nz = hD - hU;
      const len = Math.hypot(nx, ny, nz) || 1;
      nx /= len; ny /= len; nz /= len;

      positions.push(x, y, z);
      normals.push(nx, ny, nz);
      uvs.push(u, v);
    }
  }

  for (let j = 0; j < segs; j++) {
    for (let i = 0; i < segs; i++) {
      const a = j * (segs + 1) + i;
      const b = a + segs + 1;
      indices.push(a, b, a + 1);
      indices.push(a + 1, b, b + 1);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createPotteryVessel(radialSegs = 64, heightSegs = 48) {
  // Neolithic Taiwan round-bellied flared-rim jar profile
  const profileRadius = (t) => {
    const belly = Math.sin(t * Math.PI) * 0.58;
    const base = (1 - t) * 0.24;
    const neck = Math.exp(-Math.pow((t - 0.82) / 0.1, 2)) * -0.18;
    const flare = Math.pow(Math.max(0, (t - 0.82) / 0.18), 1.6) * 0.28;
    return Math.max(0.14, 0.26 + belly + base * 0.2 + neck + flare);
  };

  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];
  const height = 1.95;
  const eps = 0.005;

  for (let j = 0; j <= heightSegs; j++) {
    const t = j / heightSegs;
    const y = (t - 0.5) * height;
    const r = profileRadius(t);
    const dr = (profileRadius(Math.min(1, t + eps)) - profileRadius(Math.max(0, t - eps))) / (2 * eps * height);

    for (let i = 0; i <= radialSegs; i++) {
      const u = i / radialSegs;
      const phi = u * Math.PI * 2;
      const cosP = Math.cos(phi);
      const sinP = Math.sin(phi);

      const x = r * cosP;
      const z = r * sinP;
      let nx = cosP;
      let ny = -dr;
      let nz = sinP;
      const len = Math.hypot(nx, ny, nz) || 1;
      nx /= len; ny /= len; nz /= len;

      positions.push(x, y, z);
      normals.push(nx, ny, nz);
      uvs.push(u, t);
    }
  }

  for (let j = 0; j < heightSegs; j++) {
    for (let i = 0; i < radialSegs; i++) {
      const a = j * (radialSegs + 1) + i;
      const b = a + radialSegs + 1;
      indices.push(a, a + 1, b);
      indices.push(a + 1, b + 1, b);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createCoastalRock(radius = 0.96, latBands = 36, lonBands = 40) {
  const displace = (nx, ny, nz) => {
    const ridge1 = Math.sin(nx * 3.1 + ny * 2.4) * Math.cos(nz * 2.9 - ny * 1.7) * 0.16;
    const ridge2 = Math.sin(nx * 6.5 - nz * 5.8 + ny * 4.2) * 0.055;
    const flatten = ny < -0.35 ? (ny + 0.35) * 0.25 : 0;
    return radius * (1.0 + ridge1 + ridge2 + flatten);
  };

  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  for (let lat = 0; lat <= latBands; lat++) {
    const theta = (lat * Math.PI) / latBands;
    const sinT = Math.sin(theta);
    const cosT = Math.cos(theta);
    for (let lon = 0; lon <= lonBands; lon++) {
      const phi = (lon * 2 * Math.PI) / lonBands;
      const dx = Math.cos(phi) * sinT;
      const dy = cosT;
      const dz = Math.sin(phi) * sinT;
      const r = displace(dx, dy, dz);
      positions.push(r * dx, r * dy, r * dz);
      normals.push(0, 0, 0);
      uvs.push(1 - lon / lonBands, 1 - lat / latBands);
    }
  }

  for (let lat = 0; lat < latBands; lat++) {
    for (let lon = 0; lon < lonBands; lon++) {
      const a = lat * (lonBands + 1) + lon;
      const b = a + lonBands + 1;
      indices.push(a, b, a + 1);
      indices.push(b, b + 1, a + 1);
    }
  }

  for (let i = 0; i < indices.length; i += 3) {
    const ia = indices[i] * 3;
    const ib = indices[i + 1] * 3;
    const ic = indices[i + 2] * 3;
    const ux = positions[ib] - positions[ia];
    const uy = positions[ib + 1] - positions[ia + 1];
    const uz = positions[ib + 2] - positions[ia + 2];
    const vx = positions[ic] - positions[ia];
    const vy = positions[ic + 1] - positions[ia + 1];
    const vz = positions[ic + 2] - positions[ia + 2];
    const nx = uy * vz - uz * vy;
    const ny = uz * vx - ux * vz;
    const nz = ux * vy - uy * vx;
    for (const idx of [ia, ib, ic]) {
      normals[idx] += nx;
      normals[idx + 1] += ny;
      normals[idx + 2] += nz;
    }
  }

  for (let i = 0; i < normals.length; i += 3) {
    const len = Math.hypot(normals[i], normals[i + 1], normals[i + 2]) || 1;
    normals[i] /= len;
    normals[i + 1] /= len;
    normals[i + 2] /= len;
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createSpiralShell(turns = 2.6, spiralSegs = 68, tubeSegs = 24) {
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  for (let i = 0; i <= spiralSegs; i++) {
    const u = i / spiralSegs;
    const theta = u * turns * Math.PI * 2;
    const growth = Math.pow(u, 1.35);
    const orbitR = 0.06 + growth * 0.56;
    const tubeR = 0.03 + growth * 0.36;
    const centerY = (0.52 - u * 1.15) * 0.92;

    const cosT = Math.cos(theta);
    const sinT = Math.sin(theta);

    for (let j = 0; j <= tubeSegs; j++) {
      const v = j / tubeSegs;
      const phi = v * Math.PI * 2;
      const rib = 1.0 + 0.06 * Math.sin(theta * 6.0);
      const localR = tubeR * rib;
      const r = orbitR + localR * Math.cos(phi);
      const x = r * cosT;
      const z = r * sinT;
      const y = centerY + localR * Math.sin(phi);

      positions.push(x, y, z);
      normals.push(0, 0, 0);
      uvs.push(u, v);
    }
  }

  for (let i = 0; i < spiralSegs; i++) {
    for (let j = 0; j < tubeSegs; j++) {
      const a = i * (tubeSegs + 1) + j;
      const b = a + tubeSegs + 1;
      indices.push(a, b, a + 1);
      indices.push(b, b + 1, a + 1);
    }
  }

  for (let i = 0; i < indices.length; i += 3) {
    const ia = indices[i] * 3;
    const ib = indices[i + 1] * 3;
    const ic = indices[i + 2] * 3;
    const ux = positions[ib] - positions[ia];
    const uy = positions[ib + 1] - positions[ia + 1];
    const uz = positions[ib + 2] - positions[ia + 2];
    const vx = positions[ic] - positions[ia];
    const vy = positions[ic + 1] - positions[ia + 1];
    const vz = positions[ic + 2] - positions[ia + 2];
    const nx = uy * vz - uz * vy;
    const ny = uz * vx - ux * vz;
    const nz = ux * vy - uy * vx;
    for (const idx of [ia, ib, ic]) {
      normals[idx] += nx;
      normals[idx + 1] += ny;
      normals[idx + 2] += nz;
    }
  }

  for (let i = 0; i < normals.length; i += 3) {
    const len = Math.hypot(normals[i], normals[i + 1], normals[i + 2]) || 1;
    normals[i] /= len;
    normals[i + 1] /= len;
    normals[i + 2] /= len;
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createOceanSurface(size = 3.2, segs = 112) {
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  for (let j = 0; j <= segs; j++) {
    const v = j / segs;
    const z = (v - 0.5) * size;
    for (let i = 0; i <= segs; i++) {
      const u = i / segs;
      const x = (u - 0.5) * size;
      positions.push(x, 0, z);
      normals.push(0, 1, 0);
      uvs.push(u, v);
    }
  }

  for (let j = 0; j < segs; j++) {
    for (let i = 0; i < segs; i++) {
      const a = j * (segs + 1) + i;
      const b = a + segs + 1;
      indices.push(a, b, a + 1);
      indices.push(a + 1, b, b + 1);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createBasaltColumns() {
  // Clustered stepped hexagonal basalt prisms (inspired by Penghu columnar basalt)
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  const r = 0.255;
  const spacing = r * Math.sqrt(3) * 1.03;
  const cols = [];

  // 2-ring hex grid (19 columns) with organic stepped cliff heights
  for (let q = -2; q <= 2; q++) {
    for (let s = -2; s <= 2; s++) {
      if (Math.abs(q + s) > 2) continue;
      const cx = spacing * (q + s * 0.5);
      const cz = spacing * (s * Math.sqrt(3) * 0.5);
      const dist = Math.hypot(cx, cz);
      const hash = Math.sin(q * 12.9898 + s * 78.233) * 43758.5453;
      const rnd = hash - Math.floor(hash);
      const slope = 0.35 * (-cz * 0.65 - dist * 0.42);
      const height = Math.max(0.45, 1.38 + slope + (rnd - 0.5) * 0.48);
      cols.push({ cx, cz, height });
    }
  }

  const baseY = -0.82;
  for (const col of cols) {
    const topY = baseY + col.height;
    const hexPts = [];
    for (let k = 0; k < 6; k++) {
      const a = (k * Math.PI) / 3 + Math.PI / 6;
      hexPts.push([col.cx + Math.cos(a) * r, col.cz + Math.sin(a) * r]);
    }

    // 6 crisp flat-shaded vertical prism faces
    for (let k = 0; k < 6; k++) {
      const p0 = hexPts[k];
      const p1 = hexPts[(k + 1) % 6];
      const mx = (p0[0] + p1[0]) * 0.5 - col.cx;
      const mz = (p0[1] + p1[1]) * 0.5 - col.cz;
      const len = Math.hypot(mx, mz) || 1;
      const nx = mx / len;
      const nz = mz / len;

      const baseIdx = positions.length / 3;
      const u0 = k / 6;
      const u1 = (k + 1) / 6;
      positions.push(
        p0[0], baseY, p0[1],
        p1[0], baseY, p1[1],
        p1[0], topY, p1[1],
        p0[0], topY, p0[1]
      );
      for (let v = 0; v < 4; v++) {
        normals.push(nx, 0, nz);
      }
      uvs.push(u0, 0, u1, 0, u1, col.height * 0.65, u0, col.height * 0.65);
      indices.push(baseIdx, baseIdx + 1, baseIdx + 2, baseIdx, baseIdx + 2, baseIdx + 3);
    }

    // Flat hexagonal top cap
    const centerIdx = positions.length / 3;
    positions.push(col.cx, topY, col.cz);
    normals.push(0, 1, 0);
    uvs.push(0.5 + col.cx * 0.25, 0.5 + col.cz * 0.25);

    for (let k = 0; k < 6; k++) {
      const p = hexPts[k];
      positions.push(p[0], topY, p[1]);
      normals.push(0, 1, 0);
      uvs.push(0.5 + p[0] * 0.25, 0.5 + p[1] * 0.25);
    }
    for (let k = 0; k < 6; k++) {
      indices.push(centerIdx, centerIdx + 1 + ((k + 1) % 6), centerIdx + 1 + k);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createRiceTerrace(size = 2.85, segs = 96) {
  // Contoured mountain paddy terraces: flat reflective pools separated by steep grassy bunds
  const steps = 6.0;
  const heightFn = (x, z) => {
    const contour =
      (1.0 - (z / (size * 0.5)) * 0.5) * 0.58 +
      Math.exp(-(x * x + (z + 0.55) * (z + 0.55)) * 0.55) * 0.42 +
      Math.sin(x * 2.1 + z * 1.1) * 0.09;
    const scaled = contour * steps;
    const tier = Math.floor(scaled);
    const frac = scaled - tier;
    const bund = frac <= 0.78 ? 0.0 : (frac - 0.78) / 0.22;
    const smoothBund = bund * bund * (3.0 - 2.0 * bund);
    return ((tier + smoothBund) / steps) * 1.25 - 0.62;
  };

  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];
  const eps = 0.015;

  for (let j = 0; j <= segs; j++) {
    const v = j / segs;
    const z = (v - 0.5) * size;
    for (let i = 0; i <= segs; i++) {
      const u = i / segs;
      const x = (u - 0.5) * size;
      const y = heightFn(x, z);

      const hL = heightFn(x - eps, z);
      const hR = heightFn(x + eps, z);
      const hD = heightFn(x, z - eps);
      const hU = heightFn(x, z + eps);
      let nx = hL - hR;
      let ny = 2 * eps;
      let nz = hD - hU;
      const len = Math.hypot(nx, ny, nz) || 1;
      nx /= len; ny /= len; nz /= len;

      positions.push(x, y, z);
      normals.push(nx, ny, nz);
      uvs.push(u, v);
    }
  }

  for (let j = 0; j < segs; j++) {
    for (let i = 0; i < segs; i++) {
      const a = j * (segs + 1) + i;
      const b = a + segs + 1;
      indices.push(a, b, a + 1);
      indices.push(a + 1, b, b + 1);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createTreeTrunk(radialSegs = 48, heightSegs = 64) {
  // Organic bamboo culm / forest tree trunk with subtle curve, root flare, and nodal rings
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];
  const height = 2.25;

  for (let j = 0; j <= heightSegs; j++) {
    const t = j / heightSegs;
    const y = (t - 0.5) * height;
    const bendX = Math.sin(t * 2.2) * 0.085;
    const bendZ = Math.cos(t * 1.65) * 0.045;
    const taper = 0.44 - t * 0.11;
    const rootFlare = Math.pow(Math.max(0, 1.0 - t * 3.6), 2.0) * 0.11;
    const nodeRing = Math.pow(Math.abs(Math.sin(t * Math.PI * 3.0)), 22.0) * 0.032;
    const radius = taper + rootFlare + nodeRing;

    for (let i = 0; i <= radialSegs; i++) {
      const u = i / radialSegs;
      const phi = u * Math.PI * 2;
      const flute = 1.0 + Math.sin(phi * 5.0 + t * 2.0) * 0.018;
      const r = radius * flute;
      const x = bendX + Math.cos(phi) * r;
      const z = bendZ + Math.sin(phi) * r;
      positions.push(x, y, z);
      normals.push(0, 0, 0);
      uvs.push(u, t);
    }
  }

  for (let j = 0; j < heightSegs; j++) {
    for (let i = 0; i < radialSegs; i++) {
      const a = j * (radialSegs + 1) + i;
      const b = a + radialSegs + 1;
      indices.push(a, a + 1, b);
      indices.push(a + 1, b + 1, b);
    }
  }

  for (let i = 0; i < indices.length; i += 3) {
    const ia = indices[i] * 3;
    const ib = indices[i + 1] * 3;
    const ic = indices[i + 2] * 3;
    const ux = positions[ib] - positions[ia];
    const uy = positions[ib + 1] - positions[ia + 1];
    const uz = positions[ib + 2] - positions[ia + 2];
    const vx = positions[ic] - positions[ia];
    const vy = positions[ic + 1] - positions[ia + 1];
    const vz = positions[ic + 2] - positions[ia + 2];
    const nx = uy * vz - uz * vy;
    const ny = uz * vx - ux * vz;
    const nz = ux * vy - uy * vx;
    for (const idx of [ia, ib, ic]) {
      normals[idx] += nx;
      normals[idx + 1] += ny;
      normals[idx + 2] += nz;
    }
  }

  for (let i = 0; i < normals.length; i += 3) {
    const len = Math.hypot(normals[i], normals[i + 1], normals[i + 2]) || 1;
    normals[i] /= len;
    normals[i + 1] /= len;
    normals[i + 2] /= len;
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createFoliageTuft(bladeCount = 22, segs = 14) {
  // Arching silvergrass / coastal grass tuft with curved tapered 3D blades
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  for (let b = 0; b < bladeCount; b++) {
    const ring = b < 7 ? 0 : 1;
    const angle = (b * 2.39996) + ring * 0.45; // golden angle fan
    const radiusOffset = ring === 0 ? 0.08 + (b % 3) * 0.05 : 0.22 + (b % 5) * 0.05;
    const height = ring === 0 ? 1.55 + (b % 4) * 0.14 : 1.22 + (b % 5) * 0.13;
    const arch = ring === 0 ? 0.35 + (b % 3) * 0.12 : 0.58 + (b % 4) * 0.16;
    const baseWidth = 0.135;

    const dirX = Math.cos(angle);
    const dirZ = Math.sin(angle);
    const sideX = -dirZ;
    const sideZ = dirX;
    const rootX = dirX * radiusOffset;
    const rootZ = dirZ * radiusOffset;
    const baseIdx = positions.length / 3;

    for (let s = 0; s <= segs; s++) {
      const v = s / segs;
      const w = baseWidth * (1.0 - Math.pow(v, 1.35) * 0.92);
      const out = arch * Math.pow(v, 1.75);
      const droop = Math.pow(v, 2.6) * 0.28 * arch;
      const cx = rootX + dirX * out;
      const cy = -0.88 + v * height - droop;
      const cz = rootZ + dirZ * out;

      // Approximate tangent along blade for smooth outward normal
      const dOut = arch * 1.75 * Math.pow(Math.max(v, 0.001), 0.75);
      const dY = height - 2.6 * Math.pow(Math.max(v, 0.001), 1.6) * 0.28 * arch;
      let nx = -dirX * dY;
      let ny = dOut;
      let nz = -dirZ * dY;
      const nLen = Math.hypot(nx, ny, nz) || 1;
      nx /= nLen; ny /= nLen; nz /= nLen;

      positions.push(
        cx - sideX * w, cy, cz - sideZ * w,
        cx + sideX * w, cy, cz + sideZ * w
      );
      normals.push(nx, ny, nz, nx, ny, nz);
      uvs.push(0, v, 1, v);
    }

    for (let s = 0; s < segs; s++) {
      const i0 = baseIdx + s * 2;
      indices.push(i0, i0 + 1, i0 + 2, i0 + 1, i0 + 3, i0 + 2);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export function createCrystalCluster() {
  // Multi-pronged faceted hexagonal mineral crystal cluster (sulfur, jade, obsidian)
  const positions = [];
  const normals = [];
  const uvs = [];
  const indices = [];

  const spires = [
    { ox: 0.0, oy: -0.78, oz: 0.0, tx: 0.04, tz: -0.02, r: 0.30, h: 1.55, tip: 0.42 },
    { ox: 0.26, oy: -0.80, oz: 0.14, tx: 0.34, tz: 0.20, r: 0.21, h: 1.15, tip: 0.34 },
    { ox: -0.25, oy: -0.80, oz: 0.18, tx: -0.36, tz: 0.26, r: 0.22, h: 1.22, tip: 0.36 },
    { ox: 0.12, oy: -0.80, oz: -0.28, tx: 0.18, tz: -0.42, r: 0.20, h: 1.08, tip: 0.32 },
    { ox: -0.22, oy: -0.80, oz: -0.22, tx: -0.32, tz: -0.32, r: 0.19, h: 1.02, tip: 0.30 },
    { ox: 0.42, oy: -0.82, oz: -0.08, tx: 0.62, tz: -0.14, r: 0.15, h: 0.78, tip: 0.24 },
    { ox: -0.40, oy: -0.82, oz: -0.04, tx: -0.60, tz: -0.06, r: 0.15, h: 0.75, tip: 0.24 },
    { ox: 0.04, oy: -0.82, oz: 0.40, tx: 0.08, tz: 0.62, r: 0.16, h: 0.82, tip: 0.25 },
    { ox: -0.08, oy: -0.82, oz: -0.42, tx: -0.14, tz: -0.64, r: 0.14, h: 0.72, tip: 0.22 },
  ];

  const pushTri = (a, b, c, uva, uvb, uvc) => {
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2];
    const vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2];
    let nx = uy * vz - uz * vy;
    let ny = uz * vx - ux * vz;
    let nz = ux * vy - uy * vx;
    const len = Math.hypot(nx, ny, nz) || 1;
    nx /= len; ny /= len; nz /= len;

    const base = positions.length / 3;
    positions.push(...a, ...b, ...c);
    normals.push(nx, ny, nz, nx, ny, nz, nx, ny, nz);
    uvs.push(...uva, ...uvb, ...uvc);
    indices.push(base, base + 1, base + 2);
  };

  for (const sp of spires) {
    // Axis direction
    let ax = sp.tx, ay = 1.0, az = sp.tz;
    const aLen = Math.hypot(ax, ay, az);
    ax /= aLen; ay /= aLen; az /= aLen;

    // Orthonormal basis perpendicular to spire axis
    let ux = ay, uy = -ax, uz = 0;
    const uLen = Math.hypot(ux, uy, uz) || 1;
    ux /= uLen; uy /= uLen; uz /= uLen;
    const vx = ay * uz - az * uy;
    const vy = az * ux - ax * uz;
    const vz = ax * uy - ay * ux;

    const ringBot = [];
    const ringTop = [];
    for (let k = 0; k < 6; k++) {
      const ang = (k * Math.PI) / 3;
      const ca = Math.cos(ang);
      const sa = Math.sin(ang);
      const rx = (ux * ca + vx * sa) * sp.r;
      const ry = (uy * ca + vy * sa) * sp.r;
      const rz = (uz * ca + vz * sa) * sp.r;

      ringBot.push([sp.ox + rx, sp.oy + ry, sp.oz + rz]);
      ringTop.push([
        sp.ox + ax * sp.h + rx * 0.88,
        sp.oy + ay * sp.h + ry * 0.88,
        sp.oz + az * sp.h + rz * 0.88,
      ]);
    }
    const apex = [
      sp.ox + ax * (sp.h + sp.tip),
      sp.oy + ay * (sp.h + sp.tip),
      sp.oz + az * (sp.h + sp.tip),
    ];

    for (let k = 0; k < 6; k++) {
      const k2 = (k + 1) % 6;
      const u0 = k / 6;
      const u1 = (k + 1) / 6;
      pushTri(ringBot[k], ringBot[k2], ringTop[k2], [u0, 0], [u1, 0], [u1, 0.78]);
      pushTri(ringBot[k], ringTop[k2], ringTop[k], [u0, 0], [u1, 0.78], [u0, 0.78]);
      pushTri(ringTop[k], ringTop[k2], apex, [u0, 0.78], [u1, 0.78], [(u0 + u1) * 0.5, 1.0]);
    }
  }

  return {
    positions: new Float32Array(positions),
    normals: new Float32Array(normals),
    uvs: new Float32Array(uvs),
    indices: new Uint16Array(indices),
  };
}

export const GEOMETRY_BUILDERS = {
  sphere: createSphere,
  torus: createTorus,
  cube: createCube,
  plane: createPlane,
  terrain: createTerrain,
  pottery: createPotteryVessel,
  rock: createCoastalRock,
  shell: createSpiralShell,
  ocean: createOceanSurface,
  basalt: createBasaltColumns,
  terrace: createRiceTerrace,
  trunk: createTreeTrunk,
  foliage: createFoliageTuft,
  crystal: createCrystalCluster,
};
