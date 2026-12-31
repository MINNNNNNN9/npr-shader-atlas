# npr-shader-atlas

**WebGL2 / WGSL 風格化與自然材質圖鑑（Procedural Stylized & Natural Shader Atlas）**

聚焦於 3D 風格化美術與台灣自然生態地景，打造一個**零外部依賴、開啟瀏覽器即可即時調參**的純程式碼程序化材質與著色器庫。

> 專案已配置 GitHub Actions 自動部署至 **GitHub Pages**（見 `.github/workflows/deploy-pages.yml`），推上 `main` 即自動建置並發布線上互動版工作室。

## 工作室預覽

![NPR Shader Atlas — 黑潮海浪（Kuroshio Ocean）](docs/screenshots/studio-kuroshio.png)

| 漆器描金（Kajiya-Kay 各向異性拉絲與蒔繪金箔） | SDF 幾何布林實驗室（2D 有號距離場視覺化） |
| :---: | :---: |
| ![漆器描金](docs/screenshots/studio-lacquer-gold.png) | ![SDF 幾何布林實驗室](docs/screenshots/studio-noise-sdf.png) |

## 特色與功能

- **41 組雙後端程序化材質（100% GLSL 300 es + WGSL 覆蓋）**：不依賴外部貼圖檔，所有肌理皆由底層數學庫（Perlin、Simplex、Worley、精確 Voronoi 裂紋與多度量距離場、FBM / Ridged、Domain Warping、Curl Noise、2D SDF 布林運算、Gabor 定向波紋）即時合成。
- **三大分類與噪聲實驗室**：涵蓋台灣海岸與山林自然材質（黑潮海浪、柱狀玄武岩、七股鹽田結晶、潮間帶岩池、台灣紅檜樹皮、梯田水鏡等）、工藝與風格化材質（青瓷冰裂釉、漆器描金、水彩暈染、蠟筆肌理、藍染絞染、鑲嵌彩繪玻璃等）以及 8 組互動式噪聲／SDF 數學視覺化實驗室。
- **即時互動工作室**：支援 14 種程序化 3D 幾何載體（海面、玄武岩柱、階梯梯田、竹木樹幹、芒草葉叢、礦物晶簇、陶罐、海螺等）與 6 種頂點動態位移、雙材質左右分割對比、關鍵字搜尋、隨機探索（`R`）、Preset URL 分享、一鍵 PNG 截圖，以及 GLSL / WGSL / **Godot 4 (`.gdshader`)** 帶即時調參預設值匯出。
- **FBO 後處理管線與風格預設**：內建 Sobel 輪廓線、Kuwahara 油畫濾鏡、Ben-Day 網點版畫、9-tap Bloom 輝光、冷暖色溫分級、紙紋顆粒與海霧暗角，並提供一鍵風格預設（原色、水墨版畫、油畫筆觸、暖陽海岸）。
- **自動化品質護欄**：`npm test` 自動驗證所有著色器的 `#include` 解析、Uniform 宣告一致性、參數邊界值、#RRGGBB 色碼格式，並於 CI 透過 Khronos `glslangValidator` 與 `naga` 執行完整編譯檢查。

## 快速開始

```bash
# 啟動本地開發伺服器（零外部套件安裝）
npm run dev
# 開啟 http://localhost:4173

# 執行全部 GLSL / WGSL 著色器與 Uniform 驗證
npm test
```

## 目錄結構

```text
npr-shader-atlas/
├── index.html                  # 互動式材質圖鑑工作室
├── styles/main.css             # 深色工作室介面樣式
├── shaders/
│   ├── common/vertex.glsl      # 共用頂點著色器
│   ├── math/                   # Hash、Perlin、Simplex、Worley、Voronoi 裂紋、FBM、Curl、SDF、Gabor
│   ├── lighting/               # Cel、Ink Edge、Cross-Hatching、MatCap、Anisotropic、Fake SSS
│   ├── post/                   # FBO 後處理管線（Sobel、Kuwahara、Halftone、Bloom、色溫）
│   ├── materials/              # 41 組 GLSL 300 es 程序化材質著色器
│   └── wgsl/                   # 41 組對應 WGSL WebGPU 著色器
├── src/
│   ├── core/                   # Shader 組裝器、8 種 3D 幾何體、WebGL2 渲染器、材質目錄
│   └── ui/app.js               # 互動參數面板、搜尋、對比、截圖與原始碼檢視器
├── scripts/
│   ├── dev-server.mjs          # 零依賴本地靜態伺服器
│   └── validate-shaders.mjs    # 自動著色器語法、Include、Uniform 邊界與雙後端驗證器
└── docs/
    └── ROADMAP.md              # 模組化架構與功能演進路線圖
```

## 路線圖

詳見 [`docs/ROADMAP.md`](docs/ROADMAP.md)。
