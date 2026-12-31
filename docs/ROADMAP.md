# 模組化開發路線圖

本專案聚焦於 WebGL2（GLSL 300 es）與 WebGPU（WGSL）雙後端程序化風格化與自然材質庫，所有新增模組均需通過 `npm test`（`#include` 解析、Uniform 宣告一致性與 GLSL/WGSL 編譯驗證），並於瀏覽器工作室介面提供即時預覽與參數控制。

## 核心模組規劃

| 模組領域 | 對應目錄 | 規劃方向 |
| --- | --- | --- |
| 1. 底層數學與噪聲庫 | `shaders/math/` | 2D/3D Hash、Value/Perlin/Simplex/OpenSimplex、Worley (F1/F2/Edge/Manhattan/Chebyshev)、FBM/Ridged/Billow、Curl Noise、Domain Warping、Voronoi Cracks、Anisotropic Flow、Gabor Noise、SDF 基本形體與布林運算 |
| 2. 台灣與島嶼自然材質 | `shaders/materials/` | 黑潮海浪（深流/碎浪/浪花/岸礁泡沫）、柱狀玄武岩、潮濕苔癬、台地紅土、漂流木/原木、珊瑚礁石灰岩、頁岩層理、火山黑砂、溫泉硫磺結晶、竹節表皮、芒草葉脈、雨後泥地、火山黑曜石、紅樹林樹皮 |
| 3. 風格化與工藝材質 | `shaders/materials/` | 新石器繩紋陶、素燒彩陶、青瓷冰裂釉、手繪油畫筆觸、水彩暈染紙紋、水墨飛白邊緣、木刻版畫網點、蠟筆肌理、苧麻織布、貝殼珍珠光、玉石次表面散射風格化 |
| 4. 光照模型與 NPR 陰影 | `shaders/lighting/` | 多段 Cel Ramp、冷暖色溫偏移、MatCap 程序化合成、Rim Light 方向遮罩、Halftone / Cross-hatching 陰影、Anisotropic 髮絲高光、假次表面散射（Fake SSS） |
| 5. 後處理與鏡頭 Pass | `shaders/post/` | Sobel / Roberts Cross 輪廓線、深度法線邊緣偵測、手繪紙張疊加、Kuwahara 油畫濾鏡、Ben-Day Halftone 網點版畫、Bloom 輝光、大氣遠景霧、色彩分級 LUT |
| 6. WGSL / WebGPU 雙後端對照 | `shaders/wgsl/` | 維持所有材質 100% GLSL 300 es + WGSL 雙後端對照，並逐步支援 WebGPU 即時渲染切換與 `naga` 編譯驗證 |
| 7. 互動工作台與匯出工具 | `src/ui/`, `src/core/` | 多樣化幾何載體（地形塊、海岸岩石、陶罐等）、雙材質分割對比、Preset URL 分享、單一材質獨立 GLSL/WGSL 匯出、鍵盤快捷鍵與即時 Uniform 動畫 |
| 8. 自動化驗證與視覺回歸 | `scripts/`, `.github/` | `glslangValidator` / `naga` CI 整合、Headless 截圖基準比對、效能指令數估算、Uniform 邊界值驗證 |

## 材質實作架構原則

每個程序化材質採分層模組化設計：由底層噪聲與數學函式庫出發，逐層疊加基礎色調、表面微結構、光照與邊緣輪廓、互動式 Uniform 參數，並同步維護對應的 WGSL 實作與自動化驗證測試。
