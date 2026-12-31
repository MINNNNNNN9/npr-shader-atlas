# npr-shader-atlas

**WebGL2 / WGSL 風格化與自然材質圖鑑（Procedural Stylized & Natural Shader Atlas）**

延續 3D 風格化美術與 *Islefire（嶼火）* 的視覺方向，打造一個**零外部依賴、開啟瀏覽器即可即時調參**的純程式碼程序化材質與著色器庫。

## 特色與設計原則

- **純程式碼程序化生成**：不依賴貼圖檔，所有肌理皆由數學噪聲（Perlin、Simplex、Worley、FBM、Domain Warping）即時合成。
- **台灣與島嶼自然材質庫**：收錄黑潮海浪、玄武岩柱狀節理、苔癬岩面、紅土、原木流紋、新石器陶紋、手繪筆觸與水墨邊緣。
- **即時互動控制面板**：每個材質宣告型別化 Uniform 控制項，可於瀏覽器即時切換模型（球體、環面、方塊、平面）、光源角度與所有材質參數，並直接檢視組裝後的 GLSL 程式碼。
- **提交品質把關（Commit Quality Gate）**：每次提交皆需通過 `npm test`（包含 `#include` 解析、Uniform 宣告一致性與 Khronos `glslangValidator` 編譯檢查），並在頁面上呈現具體可見的新效果或控制項。

## 快速開始

```bash
# 啟動本地開發伺服器（零外部套件安裝）
npm run dev
# 開啟 http://localhost:4173

# 執行著色器語法與 Uniform 驗證
npm test
```

若本機安裝了 Khronos `glslangValidator`（如 `brew install glslang`），`npm test` 會自動呼叫官方 GLSL ES 3.00 編譯器進行完整語法與型別驗證；GitHub Actions CI 亦會於每次 push / PR 自動執行。

## 目錄結構

```text
npr-shader-atlas/
├── index.html                  # 互動式材質圖鑑主頁
├── styles/main.css             # 深色工作室介面樣式
├── shaders/
│   ├── common/vertex.glsl      # 共用頂點著色器
│   ├── math/                   # Hash、Perlin、Simplex、Worley、FBM、Domain Warping
│   ├── lighting/               # 風格化色階光照（Cel）、水墨輪廓（Ink Edge）
│   └── materials/              # 獨立程序化自然與風格化材質著色器
├── src/
│   ├── core/                   # Shader 組裝器、3D 幾何體、WebGL2 渲染器、材質目錄
│   └── ui/app.js               # 互動參數面板與著色器檢視器
├── scripts/
│   ├── dev-server.mjs          # 零依賴本地靜態伺服器
│   └── validate-shaders.mjs    # 自動著色器語法、Include 與 Uniform 驗證器
└── docs/
    └── ROADMAP.md              # 模組化架構與功能演進路線圖
```

## 路線圖

詳見 [`docs/ROADMAP.md`](docs/ROADMAP.md)。
