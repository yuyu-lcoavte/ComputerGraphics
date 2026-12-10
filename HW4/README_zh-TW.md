# Computer Graphics Lab 4

[English](README.md) | [繁體中文](README_zh-TW.md)

## 一、作業內容

這次作業延續 Lab 2 和 Lab 3 的程式架構，主要實作三種著色方式（Flat、Gouraud、Phong Shading），並使用重心座標與透視校正內插，計算三角形內部像素的顏色、世界座標及法向量。

另外，我也完成了 BONUS — Texture Shading，讓模型可以使用圖片作為表面紋理，並結合原本的光照效果。

### 已完成功能

- Barycentric Coordinates：計算三角形內部的重心座標。
- Perspective-Correct Interpolation：透視校正內插。
- Lighting：環境光、漫反射及鏡面反射。
- Flat / Gouraud / Phong Shading：三種著色方式。
- Depth Material：深度灰階顯示與 Z-Buffer 深度計算修正。
- Camera Control：保留 Lab 3 的 WASD、QE 相機移動功能。
- **BONUS — Texture Shading：UV 內插、紋理取樣及 Phong 光照。**

## 二、實作方式

### 1. Barycentric Coordinates — 重心座標

在 `util.pde` 的 `barycentric()` 中，先對三個頂點進行 Perspective Divide，再使用二維外積計算三角形的有向面積比例，得到三個頂點的權重。

```text
α = Area(PBC) / Area(ABC)
β = Area(APC) / Area(ABC)
γ = 1 - α - β
```

權重的總和為 1，因此可以用來內插三角形內部像素的屬性。若三角形面積為 0 或 w 為 0，則回傳無效權重並在渲染時跳過。

### 2. Perspective-Correct Interpolation — 透視校正內插

透視投影會使原本世界座標中的距離比例改變，因此不能直接使用投影後的重心權重內插世界座標、法向量或 UV。我保留各頂點透視除法前的 w，先將權重除以對應的 w，再重新正規化。

```text
a = α / wA
b = β / wB
c = γ / wC

α' = a / (a + b + c)
β' = b / (a + b + c)
γ' = c / (a + b + c)

P_attr = α' × A_attr + β' × B_attr + γ' × C_attr
```

`GameObject.Draw()` 使用 `interpolation()` 內插 Vertex Shader 傳回的屬性，再傳給 Fragment Shader。投影後的深度則另外透過平面方程式計算，不使用透視校正後的權重。

### 3. Lighting — 光照模型

在 `ColorShader.pde` 中新增共用的 `calculateLighting()`，讓三種 Shading 及 Texture Shading 使用相同的光照模型。光照在 World Space 計算。

```text
I = Iambient + Idiffuse + Ispecular
Iambient  = Ia × Ka × albedo
Idiffuse  = Ip × Kd × max(0, N · L) × albedo
R         = 2(N · L)N - L
Ispecular = Ip × Ks × max(0, R · V)^m
```

其中 `Ia` 為環境光 RGB，`Ip` 為點光源 RGB 乘上 Intensity，`N` 為表面法向量，`L` 為表面指向光源的單位向量，`V` 為表面指向相機的單位向量，`R` 為理想反射方向。RGB 相乘是逐分量計算。當 `N · L <= 0` 時，不計算鏡面反射。最後使用 `outputColor()` 將 RGB 限制在 0～1。

本次使用單一點光源及環境光，沒有另外加入距離衰減。

### 4. Flat Shading

在 `FlatVertexShader` 中，先將三個頂點轉換到 World Space，計算三角形的中心及面法向量：

```text
P = (A + B + C) / 3
N = normalize((B - A) × (C - A))
```

每個三角形只計算一次光照，並將相同顏色傳給三個頂點，所以三角形內部的像素會使用相同的顏色。

### 5. Gouraud Shading

在 `GouraudVertexShader` 中，分別計算三個頂點的世界座標及法向量，再對每個頂點計算光照。透過重心座標內插頂點 RGB，Fragment Shader 直接輸出內插後的顏色。相較於 Flat Shading，表面會較平滑，但高光若位於三角形內部，可能無法完整呈現。

### 6. Phong Shading

在 `PhongVertexShader` 中傳遞頂點的世界座標及法向量，內插後由 `PhongFragmentShader` 重新正規化法向量，並透過共用的光照函式計算每個像素的顏色。這樣可以呈現較細緻的明暗變化及鏡面反射。

| 著色方式 | 光照計算位置 | 內插內容 |
| --- | --- | --- |
| Flat | 三角形中心 | 相同顏色，內插後不變 |
| Gouraud | 頂點 | RGB 顏色 |
| Phong | 像素 | 世界座標及法向量 |

另外，`transformNormal()` 使用 Model Matrix 的三個軸向量及其長度平方，處理目前 TRS 轉換下的非等比例縮放，相當於使用線性部分的反矩陣轉置來轉換法向量。

### 7. Depth Buffer 與深度顯示

原本的 Depth Shader 直接將投影後的 Z 值當成灰階，造成模型顏色與背景太接近。因此我保留 Lab 3 的 `getDepth()`，透過投影後三角形的平面方程式計算像素深度，並在內插屬性及光照計算前先進行 Depth Test。

在 `DepthFragmentShader` 中，再將投影後的深度還原為線性深度：

```text
depth = n × f / (f - z × (f - n))
gray  = clamp((depth - n) / (100 - n), 0, 1)
```

`n`、`f` 分別是相機的 Near 與 Far。100 是自行設定的灰階顯示範圍，不會影響 Z-Buffer 的判斷。

### 8. 相機與 Inspector

這次將相機移動改為更新 `main_camera.transform.position`，使鍵盤控制與 Inspector 使用相同的位置資訊。另外修正切換物體時的材質名稱及 RGB 初始化，並在切換 Material 時保留物體原本的 RGB。

## 三、BONUS — Texture Shading

### 1. UV Mapping 與紋理取樣

使用助教提供的 `data/Textures/checker.png`，在 `setup()` 中透過 `loadImage()` 讀取圖片，再使用 `loadPixels()` 取得像素陣列。由於原本的 `cube.obj` 沒有 UV，我另外新增 `cube_texture.obj`，為立方體的六個面設定 UV 座標。

`TextureVertexShader` 繼承原本的 `PhongVertexShader`，在世界座標及法向量之外，多傳遞一組 UV。再利用前面完成的透視校正內插取得每個像素對應的 UV。

在 `sampleTexture()` 中，先將 UV 限制在 0～1，再換算成圖片座標：

```text
x = round(u × (width - 1))
y = round((1 - v) × (height - 1))
index = y × width + x
```

由於 OBJ 的 V 方向與圖片的 Y 方向相反，因此使用 `1 - v`。目前使用 Nearest Neighbor 取樣，將取得的 RGB 轉換到 0～1。

### 2. 結合 Phong Lighting

在 `TextureFragmentShader` 中，將紋理顏色與物體的 `albedo` 逐分量相乘，再使用 `calculateLighting()` 計算光照。

```text
Surface Color = Texture Color × Albedo
Final Color = Lighting(World Position, Normal, Surface Color)
```

因此貼圖仍會受到光源位置、顏色及強度影響，也可以透過 Inspector 的 RGB 調整紋理色調。如果模型沒有 UV，則使用原本的 `albedo` 計算光照，避免讀取空的 UV 資料。

### 3. Material 切換

在 `Material.pde` 中新增 `TextureMaterial`，並修改 `Renderer.pde` 的材質切換流程：

```text
Depth → Flat → Gouraud → Phong → Texture → Depth
```

## 四、實作過程與 AI 使用說明

這次先延續 Lab 3 的程式，並參考課堂筆記理解光照模型、Flat Shading、Gouraud Shading 和 Phong Shading。重心座標、透視校正及 Texture Shading 則透過 ChatGPT 的公式說明及程式碼範例輔助實作。

過程中遇到程式無法開啟、相機控制失效、Depth 顏色太接近背景及材質名稱顯示不一致等問題。我參考 ChatGPT 提供的修改方式，逐步整合到助教的 Template 中，並在 Processing 實際操作模型、光源及材質切換。BONUS 也參考了 ChatGPT 提供的 UV 取樣、Shader 與 Material 程式碼，最後透過執行截圖確認功能。README 與測試結果整理同樣有使用 ChatGPT 輔助。

## 五、操作方式

1. 使用 Processing 4（Java Mode）開啟 `HW4.pde`，按下 Run。保留 `data/` 資料夾及其他 `.pde` 檔案。
2. 點擊左上角立方體圖示，載入 `data/Meshes/` 中的 OBJ 模型。
3. 在 Hierarchy 選取模型，透過 Inspector 調整 Position、Rotation、Scale、Color，或按右下角按鈕切換 Material。
4. 選取 Light，調整光源位置、RGB 及 Intensity。若要測試貼圖，請載入 `cube_texture.obj` 並切換為 `TextureMaterial`。

| 按鍵 | 功能 |
| --- | --- |
| W / S | 相機前進 / 後退 |
| A / D | 相機左右移動 |
| Q / E | 相機上下移動 |

相機移動以世界座標軸為基準，並將移動向量正規化，避免同時按下兩個方向時速度變快。

## 六、執行結果

### 1. 三種 Shading

Flat Shading 可看出三角形之間的色差；Gouraud Shading 呈現平滑漸層；Phong Shading 可呈現較明顯的高光。以下截圖來自不同操作過程，光源、顏色及視角不一定完全相同。Flat 截圖當時選取的是 Light，因此按鈕名稱未顯示。

| Flat Shading（依畫面辨識） | Gouraud Shading | Phong Shading |
| --- | --- | --- |
| ![Flat](screenshots/04_flat.png) | ![Gouraud](screenshots/08_gouraud.png) | ![Phong](screenshots/01_phong.png) |

### 2. Depth Material

調整同一立方體的 Z 座標，近處呈現較深的灰階，遠處變小且灰階較亮。

| 近處 | 遠處 |
| --- | --- |
| ![Depth near](screenshots/11_depth_near.png) | ![Depth far](screenshots/12_depth_far.png) |

### 3. Lighting — 環境光與紅色光源

將 Intensity 設為 0 時，漫反射及鏡面反射消失，模型只剩環境光。將 Light RGB 設為 (1, 0, 0) 並提高強度後，受光區域呈現紅色。

| Intensity = 0 | Red Light |
| --- | --- |
| ![Ambient only](screenshots/09_ambient_only.png) | ![Red light](screenshots/10_red_light.png) |

### 4. BONUS — Texture Shading

使用相同的 `cube_texture.obj`、位置、旋轉及縮放，比較 PhongMaterial 與 TextureMaterial。切換後模型表面出現彩色格紋，仍保有光照及高光。

| Phong Material | Texture Material |
| --- | --- |
| ![Phong](screenshots/01_phong.png) | ![Texture](screenshots/02_texture.png) |

調整旋轉及視角後，紋理仍附著在模型表面。

| 旋轉模型 | 改變視角與距離 |
| --- | --- |
| ![Texture rotation](screenshots/05_texture_rotation.png) | ![Texture camera](screenshots/06_texture_camera.png) |

調整物體 RGB 後，紋理呈現不同色調。沒有 UV 的 `bunny.obj` 使用 TextureMaterial 時則退回一般光照效果。

| 紋理 RGB 調整 | 無 UV 的模型 |
| --- | --- |
| ![Texture tint](screenshots/07_texture_tint.png) | ![No UV fallback](screenshots/13_texture_no_uv.png) |

### 5. 非等比例縮放與多物體渲染

將立方體 Scale 設為 (0.1, 2.025, 3)，仍可顯示光影。載入兩個立方體及 bunny 後，觀察不同物體的遮擋及顯示結果。

![Nonuniform scale](screenshots/14_nonuniform_scale.png)

| 多物體渲染 | 改變視角後 |
| --- | --- |
| ![Multiple objects](screenshots/15_multiple_objects.png) | ![Multiple objects view](screenshots/16_multiple_objects_view.png) |

以上為實際操作的視覺測試，尚未另外進行透視校正的數值單元測試、反轉繪製順序的深度驗證或完整近裁切面測試。目前貼圖使用固定圖片與最近鄰取樣，未實作雙線性過濾或 Normal Mapping。

## 七、參考資料

- 課堂筆記：Normal Vector、Z-Buffer、Lighting、Flat / Gouraud / Phong Shading
- [Computer Graphics Lab 4 作業說明](https://hackmd.io/@lab31718/ncu-cg/%2FqDroxBhZReCDMGJJO3z2Lg)
- 助教提供的 Processing Lab 4 Template、OBJ 模型及紋理圖片
