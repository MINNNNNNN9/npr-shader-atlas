// Material-aware 3D showcase staging & vertex displacement presets
// displaceMode: 0 = static, 1 = Gerstner ocean waves, 2 = gentle water ripples,
//               3 = hanging cloth wind billow, 4 = root-anchored botanical wind sway,
//               5 = geological surface relief

export const DISPLACE_MODE_LABELS = {
  0: '靜態模型',
  1: '3D 海浪（Gerstner）',
  2: '水面漣漪',
  3: '飄動布面',
  4: '草木搖曳',
  5: '地質起伏',
};

const MATERIAL_STAGE_MAP = {
  // Water & coastal dynamics
  kuroshio_ocean: { geometry: 'ocean', displaceMode: 1, displaceAmp: 1.0, pitch: 0.46, distance: 3.3 },
  hotspring_pool: { geometry: 'ocean', displaceMode: 2, displaceAmp: 0.65, pitch: 0.52, distance: 3.15 },
  intertidal_tidepool: { geometry: 'ocean', displaceMode: 2, displaceAmp: 0.55, pitch: 0.54, distance: 3.15 },
  wet_mudflat: { geometry: 'ocean', displaceMode: 2, displaceAmp: 0.35, pitch: 0.52, distance: 3.15 },
  rice_terrace_water: { geometry: 'terrace', displaceMode: 2, displaceAmp: 0.45, pitch: 0.56, distance: 3.25 },

  // Iconic geological formations
  columnar_basalt: { geometry: 'basalt', displaceMode: 0, displaceAmp: 0.0, pitch: 0.42, distance: 3.15 },
  sulfur_crystal: { geometry: 'crystal', displaceMode: 0, displaceAmp: 0.0, pitch: 0.30, distance: 3.05 },
  jade_sss: { geometry: 'crystal', displaceMode: 0, displaceAmp: 0.0, pitch: 0.28, distance: 3.0 },
  obsidian_glass: { geometry: 'crystal', displaceMode: 0, displaceAmp: 0.0, pitch: 0.30, distance: 3.0 },

  // Flora & organic timber
  silvergrass_blade: { geometry: 'foliage', displaceMode: 4, displaceAmp: 0.95, pitch: 0.22, distance: 3.15 },
  bamboo_culm: { geometry: 'trunk', displaceMode: 4, displaceAmp: 0.45, pitch: 0.16, distance: 3.05 },
  taiwan_cypress_bark: { geometry: 'trunk', displaceMode: 5, displaceAmp: 0.35, pitch: 0.16, distance: 3.0 },
  mangrove_bark: { geometry: 'trunk', displaceMode: 5, displaceAmp: 0.38, pitch: 0.18, distance: 3.0 },
  driftwood_bark: { geometry: 'trunk', displaceMode: 5, displaceAmp: 0.32, pitch: 0.18, distance: 3.0 },

  // Textiles & architectural glass
  woven_ramie: { geometry: 'plane', displaceMode: 3, displaceAmp: 0.85, pitch: 0.14, distance: 2.9 },
  indigo_shibori_dye: { geometry: 'plane', displaceMode: 3, displaceAmp: 0.85, pitch: 0.14, distance: 2.9 },
  stained_glass_mosaic: { geometry: 'plane', displaceMode: 0, displaceAmp: 0.0, pitch: 0.08, distance: 2.85 },

  // Craft vessels & coastal shells
  neolithic_pottery: { geometry: 'pottery', displaceMode: 0, displaceAmp: 0.0, pitch: 0.22, distance: 3.0 },
  painted_terracotta: { geometry: 'pottery', displaceMode: 0, displaceAmp: 0.0, pitch: 0.22, distance: 3.0 },
  celadon_crackle: { geometry: 'pottery', displaceMode: 0, displaceAmp: 0.0, pitch: 0.22, distance: 3.0 },
  lacquer_gold: { geometry: 'pottery', displaceMode: 0, displaceAmp: 0.0, pitch: 0.22, distance: 3.0 },
  abalone_nacre: { geometry: 'shell', displaceMode: 0, displaceAmp: 0.0, pitch: 0.25, distance: 2.95 },

  // Coastal rocks & land surfaces
  mossy_stone: { geometry: 'rock', displaceMode: 5, displaceAmp: 0.35, pitch: 0.25, distance: 3.0 },
  coral_limestone: { geometry: 'rock', displaceMode: 5, displaceAmp: 0.45, pitch: 0.25, distance: 3.0 },
  shale_strata: { geometry: 'rock', displaceMode: 5, displaceAmp: 0.38, pitch: 0.25, distance: 3.0 },
  laterite_soil: { geometry: 'terrain', displaceMode: 5, displaceAmp: 0.32, pitch: 0.52, distance: 3.15 },
  volcanic_black_sand: { geometry: 'terrain', displaceMode: 5, displaceAmp: 0.28, pitch: 0.52, distance: 3.15 },
  saltpan_crust: { geometry: 'terrain', displaceMode: 5, displaceAmp: 0.35, pitch: 0.52, distance: 3.15 },
};

const DEFAULT_STAGE = {
  geometry: 'sphere',
  displaceMode: 0,
  displaceAmp: 0.0,
  pitch: 0.25,
  distance: 3.1,
};

export function getStagePresetForMaterial(materialId) {
  return MATERIAL_STAGE_MAP[materialId] || DEFAULT_STAGE;
}
