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
};
