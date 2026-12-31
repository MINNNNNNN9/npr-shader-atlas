import { MATERIAL_CATALOG } from '../core/catalog.js';
import { composeShaderSource, createBrowserShaderLoader } from '../core/shaderComposer.js';
import { WebGLAtlasRenderer } from '../core/webglRenderer.js';
import { DISPLACE_MODE_LABELS, getStagePresetForMaterial } from '../core/stagePresets.js';
import { exportGodot4Shader } from '../core/godotExporter.js';

const loadShader = createBrowserShaderLoader('./shaders/');
const canvas = document.getElementById('gl-canvas');
const renderer = new WebGLAtlasRenderer(canvas);

const materialListEl = document.getElementById('material-list');
const controlsEl = document.getElementById('uniform-controls');
const activeTitleEl = document.getElementById('active-title');
const activeSubtitleEl = document.getElementById('active-subtitle');
const activeDescEl = document.getElementById('active-desc');
const statusPillEl = document.getElementById('status-pill');
const fpsEl = document.getElementById('fps-counter');
const sourceDrawerEl = document.getElementById('source-drawer');
const sourceTitleEl = document.getElementById('source-title');
const sourceCodeEl = document.getElementById('source-code');
const tabGlslBtn = document.getElementById('tab-glsl');
const tabWgslBtn = document.getElementById('tab-wgsl');
const tabGodotBtn = document.getElementById('tab-godot');
const exportBtn = document.getElementById('export-shader');
const exportGodotBtn = document.getElementById('export-godot');
const copyPresetBtn = document.getElementById('copy-preset');
const compareToggleEl = document.getElementById('compare-toggle');
const compareSelectEl = document.getElementById('compare-select');
const compareSplitEl = document.getElementById('compare-split');
const splitDividerEl = document.getElementById('split-divider');
const materialSearchEl = document.getElementById('material-search');
const geometrySelectEl = document.getElementById('geometry-select');
const autoStageEl = document.getElementById('auto-stage');
const displaceModeEl = document.getElementById('displace-mode');
const displaceModeLabelEl = document.getElementById('displace-mode-label');
const displaceAmpEl = document.getElementById('displace-amp');
const displaceAmpValEl = document.getElementById('displace-amp-val');

let autoStageEnabled = true;
let activeCategory = 'all';
let searchQuery = '';
let activeMaterialId = MATERIAL_CATALOG[0].id;
let compareMaterialId = MATERIAL_CATALOG[1].id;
let activeUniforms = [];
let vertexSourceCache = null;
let activeSourceTab = 'glsl';
let currentGlslSource = '';
let currentWgslSource = '';

function cloneUniforms(uniforms) {
  return uniforms.map((u) => ({ ...u }));
}

function updateCategoryCounts() {
  const allBtn = document.querySelector('.filter-btn[data-category="all"]');
  if (allBtn) {
    allBtn.textContent = `全部 (${MATERIAL_CATALOG.length})`;
  }
}

function renderMaterialList() {
  materialListEl.innerHTML = '';
  const q = searchQuery.trim().toLowerCase();
  const items = MATERIAL_CATALOG.filter((m) => {
    if (activeCategory !== 'all' && m.category !== activeCategory) return false;
    if (!q) return true;
    return (
      m.name.toLowerCase().includes(q) ||
      m.enName.toLowerCase().includes(q) ||
      m.id.toLowerCase().includes(q) ||
      m.description.toLowerCase().includes(q)
    );
  });

  if (items.length === 0) {
    const empty = document.createElement('p');
    empty.className = 'empty-state';
    empty.textContent = '找不到符合條件的材質';
    materialListEl.appendChild(empty);
    return;
  }

  for (const item of items) {
    const btn = document.createElement('button');
    btn.className = `material-card${item.id === activeMaterialId ? ' active' : ''}`;
    const wgslBadge = item.wgslPath ? ' · WGSL' : '';
    const catLabel = item.category === 'natural' ? '自然' : item.category === 'stylized' ? '風格化' : '噪聲';
    btn.innerHTML = `
      <div class="material-card-top">
        <strong>${item.name}</strong>
        <span class="cat-tag">${catLabel}${wgslBadge}</span>
      </div>
      <small>${item.enName}</small>
    `;
    btn.addEventListener('click', () => selectMaterial(item.id));
    materialListEl.appendChild(btn);
  }
}

function renderUniformControls() {
  controlsEl.innerHTML = '';
  for (const u of activeUniforms) {
    if (u.type === 'float') {
      const label = document.createElement('label');
      label.className = 'control-row';
      const valSpan = document.createElement('span');
      valSpan.textContent = Number(u.value).toFixed(2);

      const meta = document.createElement('div');
      meta.className = 'control-meta';
      const nameSpan = document.createElement('span');
      nameSpan.textContent = u.label;
      meta.append(nameSpan, valSpan);

      const input = document.createElement('input');
      input.type = 'range';
      input.min = u.min;
      input.max = u.max;
      input.step = u.step;
      input.value = u.value;
      input.addEventListener('input', () => {
        u.value = parseFloat(input.value);
        valSpan.textContent = u.value.toFixed(2);
        if (activeSourceTab === 'godot') refreshSourceInspector();
      });

      label.append(meta, input);
      controlsEl.appendChild(label);
    } else if (u.type === 'color') {
      const row = document.createElement('label');
      row.className = 'color-row';
      const nameSpan = document.createElement('span');
      nameSpan.textContent = u.label;

      const input = document.createElement('input');
      input.type = 'color';
      input.value = u.value;
      input.addEventListener('input', () => {
        u.value = input.value;
        if (activeSourceTab === 'godot') refreshSourceInspector();
      });

      row.append(nameSpan, input);
      controlsEl.appendChild(row);
    }
  }
}

function getCurrentLightDir() {
  const cosE = Math.cos(renderer.light.elevation);
  return [
    cosE * Math.sin(renderer.light.azimuth),
    Math.sin(renderer.light.elevation),
    cosE * Math.cos(renderer.light.azimuth),
  ];
}

function buildCurrentGodotSource() {
  const mat = MATERIAL_CATALOG.find((m) => m.id === activeMaterialId);
  if (!mat || !currentGlslSource) return '';
  return exportGodot4Shader({
    material: mat,
    composedGlsl: currentGlslSource,
    activeUniforms,
    lightDir: getCurrentLightDir(),
    displacement: renderer.displacement,
    geometry: renderer.currentGeometry,
  });
}

function downloadTextFile(filename, content) {
  const blob = new Blob([content], { type: 'text/plain;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

function refreshSourceInspector() {
  const mat = MATERIAL_CATALOG.find((m) => m.id === activeMaterialId);
  if (!mat) return;

  tabGlslBtn.classList.toggle('active', activeSourceTab === 'glsl');
  tabWgslBtn.classList.toggle('active', activeSourceTab === 'wgsl');
  if (tabGodotBtn) tabGodotBtn.classList.toggle('active', activeSourceTab === 'godot');

  if (activeSourceTab === 'godot') {
    sourceTitleEl.textContent = `Godot 4 (.gdshader) — ${mat.id}.gdshader`;
    sourceCodeEl.textContent = buildCurrentGodotSource();
  } else if (activeSourceTab === 'wgsl') {
    if (mat.wgslPath && currentWgslSource) {
      sourceTitleEl.textContent = `WGSL — ${mat.wgslPath}`;
      sourceCodeEl.textContent = currentWgslSource;
    } else {
      const supported = MATERIAL_CATALOG.filter((m) => m.wgslPath).map((m) => `${m.name} (${m.id})`).join('、');
      sourceTitleEl.textContent = `WGSL — ${mat.id} (尚未移植)`;
      sourceCodeEl.textContent = `// 此材質尚未建立 WGSL 對照版本。\n// 目前已支援 WGSL 對照的材質（${MATERIAL_CATALOG.filter((m) => m.wgslPath).length} 組）：\n// ${supported}`;
    }
  } else {
    sourceTitleEl.textContent = `GLSL 300 es — ${mat.shaderPath}`;
    sourceCodeEl.textContent = currentGlslSource;
  }
}

async function selectMaterial(id, presetOverrides = null) {
  const mat = MATERIAL_CATALOG.find((m) => m.id === id);
  if (!mat) return;

  activeMaterialId = mat.id;
  activeUniforms = cloneUniforms(mat.uniforms);
  if (presetOverrides) {
    for (const u of activeUniforms) {
      if (Object.prototype.hasOwnProperty.call(presetOverrides, u.name)) {
        u.value = u.type === 'float' ? Number(presetOverrides[u.name]) : String(presetOverrides[u.name]);
      }
    }
  }

  activeTitleEl.textContent = mat.name;
  activeSubtitleEl.textContent = `${mat.enName} · ${mat.shaderPath}`;
  activeDescEl.textContent = mat.description;

  if (autoStageEnabled) {
    applyMaterialStage(mat.id);
  }

  renderMaterialList();
  renderUniformControls();

  statusPillEl.textContent = '編譯中...';
  statusPillEl.className = 'status-pill';

  try {
    if (!vertexSourceCache) {
      vertexSourceCache = await composeShaderSource('common/vertex.glsl', loadShader);
    }
    const fragSource = await composeShaderSource(mat.shaderPath, loadShader);
    renderer.compileProgram(vertexSourceCache, fragSource, activeUniforms);
    currentGlslSource = fragSource;
    currentWgslSource = mat.wgslPath ? await loadShader(mat.wgslPath) : '';

    refreshSourceInspector();
    statusPillEl.textContent = '編譯成功';
    statusPillEl.className = 'status-pill ok';
  } catch (err) {
    console.error(err);
    statusPillEl.textContent = '編譯失敗';
    statusPillEl.className = 'status-pill err';
    sourceCodeEl.textContent = String(err.message || err);
  }
}

function parsePresetFromHash() {
  if (!window.location.hash || window.location.hash.length < 2) return null;
  const params = new URLSearchParams(window.location.hash.slice(1));
  const id = params.get('m');
  if (!id || !MATERIAL_CATALOG.some((m) => m.id === id)) return null;
  const overrides = {};
  for (const [k, v] of params.entries()) {
    if (k !== 'm') overrides[k] = v;
  }
  return { id, overrides };
}

// Post-processing pipeline initialization & controls
async function initPostProcessing() {
  try {
    const postVert = await composeShaderSource('post/fullscreen_vert.glsl', loadShader);
    const postFrag = await composeShaderSource('post/stylized_post.glsl', loadShader);
    renderer.compilePostProgram(postVert, postFrag);
  } catch (err) {
    console.error('Post-processing init failed:', err);
  }
}

const POST_SLIDER_BINDINGS = [
  ['post-outline', 'post-outline-val', 'outlineStrength'],
  ['post-threshold', 'post-threshold-val', 'outlineThreshold'],
  ['post-kuwahara', 'post-kuwahara-val', 'kuwaharaMix'],
  ['post-halftone', 'post-halftone-val', 'halftoneMix'],
  ['post-bloom', 'post-bloom-val', 'bloomStrength'],
  ['post-grain', 'post-grain-val', 'paperGrain'],
  ['post-vignette', 'post-vignette-val', 'vignette'],
  ['post-sat', 'post-sat-val', 'saturation'],
  ['post-temp', 'post-temp-val', 'colorTemp'],
];

const POST_PRESETS = {
  clean: {
    outlineStrength: 0.0,
    outlineThreshold: 0.18,
    kuwaharaMix: 0.0,
    halftoneMix: 0.0,
    bloomStrength: 0.0,
    paperGrain: 0.18,
    vignette: 0.28,
    saturation: 1.05,
    colorTemp: 0.0,
  },
  ink: {
    outlineStrength: 0.86,
    outlineThreshold: 0.14,
    kuwaharaMix: 0.2,
    halftoneMix: 0.42,
    bloomStrength: 0.0,
    paperGrain: 0.56,
    vignette: 0.36,
    saturation: 0.45,
    colorTemp: -0.15,
  },
  oil: {
    outlineStrength: 0.18,
    outlineThreshold: 0.24,
    kuwaharaMix: 0.84,
    halftoneMix: 0.0,
    bloomStrength: 0.35,
    paperGrain: 0.34,
    vignette: 0.24,
    saturation: 1.25,
    colorTemp: 0.15,
  },
  sunset: {
    outlineStrength: 0.08,
    outlineThreshold: 0.22,
    kuwaharaMix: 0.12,
    halftoneMix: 0.0,
    bloomStrength: 0.75,
    paperGrain: 0.22,
    vignette: 0.38,
    saturation: 1.2,
    colorTemp: 0.55,
  },
};

function applyPostPreset(presetKey) {
  const preset = POST_PRESETS[presetKey];
  if (!preset) return;
  for (const [inputId, valueId, key] of POST_SLIDER_BINDINGS) {
    const val = preset[key];
    renderer.post[key] = val;
    const input = document.getElementById(inputId);
    const label = document.getElementById(valueId);
    if (input) input.value = String(val);
    if (label) label.textContent = val.toFixed(2);
  }
  document.querySelectorAll('[data-post-preset]').forEach((btn) => {
    btn.classList.toggle('active', btn.dataset.postPreset === presetKey);
  });
}

function bindPostSlider(inputId, valueId, key) {
  const input = document.getElementById(inputId);
  const label = document.getElementById(valueId);
  if (!input || !label) return;
  input.addEventListener('input', () => {
    const val = parseFloat(input.value);
    renderer.post[key] = val;
    label.textContent = val.toFixed(2);
    document.querySelectorAll('[data-post-preset]').forEach((btn) => btn.classList.remove('active'));
  });
}

for (const [inputId, valueId, key] of POST_SLIDER_BINDINGS) {
  bindPostSlider(inputId, valueId, key);
}

document.querySelectorAll('[data-post-preset]').forEach((btn) => {
  btn.addEventListener('click', () => applyPostPreset(btn.dataset.postPreset));
});

// Dual-material split-screen compare controls
async function loadCompareMaterial(id) {
  const mat = MATERIAL_CATALOG.find((m) => m.id === id);
  if (!mat) return;
  compareMaterialId = mat.id;
  try {
    if (!vertexSourceCache) {
      vertexSourceCache = await composeShaderSource('common/vertex.glsl', loadShader);
    }
    const fragSource = await composeShaderSource(mat.shaderPath, loadShader);
    renderer.compileCompareProgram(vertexSourceCache, fragSource, cloneUniforms(mat.uniforms));
  } catch (err) {
    console.error('Compare shader compile failed:', err);
  }
}

function initCompareControls() {
  if (!compareSelectEl || !compareToggleEl || !compareSplitEl) return;
  compareSelectEl.innerHTML = '';
  for (const m of MATERIAL_CATALOG) {
    const opt = document.createElement('option');
    opt.value = m.id;
    opt.textContent = `右：${m.name}`;
    if (m.id === compareMaterialId) opt.selected = true;
    compareSelectEl.appendChild(opt);
  }

  compareToggleEl.addEventListener('change', async () => {
    const on = compareToggleEl.checked;
    renderer.compareEnabled = on;
    compareSelectEl.classList.toggle('hidden', !on);
    compareSplitEl.classList.toggle('hidden', !on);
    splitDividerEl.classList.toggle('hidden', !on);
    if (on && !renderer.programB) {
      await loadCompareMaterial(compareMaterialId);
    }
  });

  compareSelectEl.addEventListener('change', () => {
    loadCompareMaterial(compareSelectEl.value);
  });

  compareSplitEl.addEventListener('input', () => {
    const ratio = parseFloat(compareSplitEl.value);
    renderer.splitRatio = ratio;
    splitDividerEl.style.left = `${(ratio * 100).toFixed(1)}%`;
  });
}

// Source tabs & export
tabGlslBtn.addEventListener('click', () => {
  activeSourceTab = 'glsl';
  refreshSourceInspector();
});
tabWgslBtn.addEventListener('click', () => {
  activeSourceTab = 'wgsl';
  refreshSourceInspector();
});
if (tabGodotBtn) {
  tabGodotBtn.addEventListener('click', () => {
    activeSourceTab = 'godot';
    refreshSourceInspector();
  });
}

exportBtn.addEventListener('click', () => {
  if (activeSourceTab === 'godot') {
    downloadTextFile(`${activeMaterialId}.gdshader`, buildCurrentGodotSource());
    return;
  }
  const isWgsl = activeSourceTab === 'wgsl' && currentWgslSource;
  const content = isWgsl ? currentWgslSource : currentGlslSource;
  const ext = isWgsl ? 'wgsl' : 'glsl';
  downloadTextFile(`${activeMaterialId}.${ext}`, content);
});

if (exportGodotBtn) {
  exportGodotBtn.addEventListener('click', () => {
    const gdSource = buildCurrentGodotSource();
    if (!gdSource) return;
    downloadTextFile(`${activeMaterialId}.gdshader`, gdSource);
  });
}

copyPresetBtn.addEventListener('click', async () => {
  const params = new URLSearchParams();
  params.set('m', activeMaterialId);
  for (const u of activeUniforms) {
    params.set(u.name, String(u.value));
  }
  const shareUrl = `${window.location.origin}${window.location.pathname}#${params.toString()}`;
  window.history.replaceState(null, '', `#${params.toString()}`);
  try {
    await navigator.clipboard.writeText(shareUrl);
    copyPresetBtn.textContent = '已複製！';
    setTimeout(() => {
      copyPresetBtn.textContent = '分享連結';
    }, 1400);
  } catch {
    copyPresetBtn.textContent = '已更新網址';
    setTimeout(() => {
      copyPresetBtn.textContent = '分享連結';
    }, 1400);
  }
});

// Search input filter
if (materialSearchEl) {
  materialSearchEl.addEventListener('input', () => {
    searchQuery = materialSearchEl.value;
    renderMaterialList();
  });
}

// Category filters
document.querySelectorAll('.filter-btn').forEach((btn) => {
  btn.addEventListener('click', () => {
    document.querySelectorAll('.filter-btn').forEach((b) => b.classList.remove('active'));
    btn.classList.add('active');
    activeCategory = btn.dataset.category;
    renderMaterialList();
  });
});

function syncGeometryButtons(geo) {
  if (geometrySelectEl) geometrySelectEl.value = geo;
  document.querySelectorAll('[data-geo]').forEach((b) => {
    b.classList.toggle('active', b.dataset.geo === geo);
  });
}

function syncDisplacementUI(mode, amplitude) {
  renderer.displacement.mode = mode;
  renderer.displacement.amplitude = amplitude;
  if (displaceModeEl) displaceModeEl.value = String(mode);
  if (displaceModeLabelEl) displaceModeLabelEl.textContent = DISPLACE_MODE_LABELS[mode] || '靜態模型';
  if (displaceAmpEl) displaceAmpEl.value = String(amplitude);
  if (displaceAmpValEl) displaceAmpValEl.textContent = Number(amplitude).toFixed(2);
}

function applyMaterialStage(materialId) {
  const stage = getStagePresetForMaterial(materialId);
  renderer.setGeometry(stage.geometry);
  syncGeometryButtons(stage.geometry);
  syncDisplacementUI(stage.displaceMode, stage.displaceAmp);
  renderer.orbit.pitch = stage.pitch;
  renderer.orbit.distance = stage.distance;
}

if (autoStageEl) {
  autoStageEl.addEventListener('change', () => {
    autoStageEnabled = autoStageEl.checked;
    if (autoStageEnabled) {
      applyMaterialStage(activeMaterialId);
    }
  });
}

if (displaceModeEl) {
  displaceModeEl.addEventListener('change', () => {
    const mode = Number(displaceModeEl.value);
    const amp = mode > 0 && renderer.displacement.amplitude < 0.05 ? 0.85 : renderer.displacement.amplitude;
    syncDisplacementUI(mode, amp);
  });
}

if (displaceAmpEl) {
  displaceAmpEl.addEventListener('input', () => {
    const amp = parseFloat(displaceAmpEl.value);
    renderer.displacement.amplitude = amp;
    if (displaceAmpValEl) displaceAmpValEl.textContent = amp.toFixed(2);
  });
}

// Geometry switchers (quick chips + full 14-model selector)
if (geometrySelectEl) {
  geometrySelectEl.addEventListener('change', () => {
    const geo = geometrySelectEl.value;
    syncGeometryButtons(geo);
    renderer.setGeometry(geo);
  });
}

document.querySelectorAll('[data-geo]').forEach((btn) => {
  btn.addEventListener('click', () => {
    syncGeometryButtons(btn.dataset.geo);
    renderer.setGeometry(btn.dataset.geo);
  });
});

// Auto rotate & reset & source drawer
document.getElementById('auto-rotate').addEventListener('change', (e) => {
  renderer.autoRotate = e.target.checked;
});

function selectRandomMaterial() {
  const candidates = MATERIAL_CATALOG.filter((m) => m.id !== activeMaterialId);
  if (candidates.length === 0) return;
  const picked = candidates[Math.floor(Math.random() * candidates.length)];
  selectMaterial(picked.id);
}

const randomMatBtn = document.getElementById('random-material');
if (randomMatBtn) {
  randomMatBtn.addEventListener('click', selectRandomMaterial);
}

document.getElementById('reset-params').addEventListener('click', () => {
  const mat = MATERIAL_CATALOG.find((m) => m.id === activeMaterialId);
  if (!mat) return;
  activeUniforms.forEach((u, idx) => {
    u.value = mat.uniforms[idx].value;
  });
  renderUniformControls();
});

const saveSnapshotBtn = document.getElementById('save-snapshot');
if (saveSnapshotBtn) {
  saveSnapshotBtn.addEventListener('click', () => {
    renderer.render(performance.now() / 1000, 0);
    const dataUrl = canvas.toDataURL('image/png');
    const a = document.createElement('a');
    a.href = dataUrl;
    a.download = `${activeMaterialId}-${renderer.currentGeometry}.png`;
    a.click();
  });
}

document.getElementById('toggle-source').addEventListener('click', () => {
  sourceDrawerEl.classList.toggle('hidden');
});
document.getElementById('close-source').addEventListener('click', () => {
  sourceDrawerEl.classList.add('hidden');
});

// Light direction controls
const azInput = document.getElementById('light-azimuth');
const elInput = document.getElementById('light-elevation');
const azVal = document.getElementById('light-az-val');
const elVal = document.getElementById('light-el-val');

azInput.addEventListener('input', () => {
  renderer.light.azimuth = parseFloat(azInput.value);
  azVal.textContent = `${Math.round((renderer.light.azimuth * 180) / Math.PI)}°`;
});
elInput.addEventListener('input', () => {
  renderer.light.elevation = parseFloat(elInput.value);
  elVal.textContent = `${Math.round((renderer.light.elevation * 180) / Math.PI)}°`;
});

// Orbit camera interaction
let dragging = false;
let lastX = 0;
let lastY = 0;

canvas.addEventListener('pointerdown', (e) => {
  dragging = true;
  lastX = e.clientX;
  lastY = e.clientY;
  canvas.setPointerCapture(e.pointerId);
});

canvas.addEventListener('pointermove', (e) => {
  if (!dragging) return;
  const dx = e.clientX - lastX;
  const dy = e.clientY - lastY;
  lastX = e.clientX;
  lastY = e.clientY;
  renderer.orbit.yaw -= dx * 0.008;
  renderer.orbit.pitch = Math.max(-1.35, Math.min(1.35, renderer.orbit.pitch + dy * 0.008));
});

canvas.addEventListener('pointerup', () => {
  dragging = false;
});

canvas.addEventListener('wheel', (e) => {
  e.preventDefault();
  renderer.orbit.distance = Math.max(1.8, Math.min(6.5, renderer.orbit.distance + e.deltaY * 0.002));
}, { passive: false });

// Animation loop
let lastTime = performance.now();
let fpsFrames = 0;
let fpsTimer = 0;

function tick(now) {
  const dt = Math.min((now - lastTime) / 1000, 0.1);
  lastTime = now;

  renderer.render(now / 1000, dt);

  fpsFrames += 1;
  fpsTimer += dt;
  if (fpsTimer >= 0.5) {
    fpsEl.textContent = `${Math.round(fpsFrames / fpsTimer)} FPS`;
    fpsFrames = 0;
    fpsTimer = 0;
  }
  requestAnimationFrame(tick);
}

// Keyboard shortcuts: Up/Down materials, Space rotate, G source drawer, 1-9 geometry
const GEO_KEYS = ['sphere', 'torus', 'cube', 'plane', 'terrain', 'pottery', 'rock', 'shell', 'ocean'];
window.addEventListener('keydown', (e) => {
  if (e.target && ['INPUT', 'SELECT', 'TEXTAREA'].includes(e.target.tagName)) return;
  if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
    e.preventDefault();
    const idx = MATERIAL_CATALOG.findIndex((m) => m.id === activeMaterialId);
    const nextIdx = (idx + (e.key === 'ArrowDown' ? 1 : -1) + MATERIAL_CATALOG.length) % MATERIAL_CATALOG.length;
    selectMaterial(MATERIAL_CATALOG[nextIdx].id);
  } else if (e.key === ' ') {
    e.preventDefault();
    const rotEl = document.getElementById('auto-rotate');
    renderer.autoRotate = !renderer.autoRotate;
    if (rotEl) rotEl.checked = renderer.autoRotate;
  } else if (e.key.toLowerCase() === 'g') {
    sourceDrawerEl.classList.toggle('hidden');
  } else if (e.key.toLowerCase() === 'r') {
    selectRandomMaterial();
  } else if (e.key >= '1' && e.key <= '9') {
    const geo = GEO_KEYS[Number(e.key) - 1];
    if (geo) {
      syncGeometryButtons(geo);
      renderer.setGeometry(geo);
    }
  }
});

updateCategoryCounts();
initCompareControls();
initPostProcessing();
const initialPreset = parsePresetFromHash();
if (initialPreset) {
  selectMaterial(initialPreset.id, initialPreset.overrides);
} else {
  selectMaterial(activeMaterialId);
}
requestAnimationFrame(tick);
