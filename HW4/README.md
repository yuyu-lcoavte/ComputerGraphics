# Computer Graphics Lab 4

[English](README.md) | [繁體中文](README_zh-TW.md)

## 1. Assignment Overview

This lab builds on Lab 2 and Lab 3 using the provided Processing framework. I implemented Flat, Gouraud, and Phong Shading, together with barycentric coordinates and perspective-correct interpolation for pixel colors, world-space positions, and normals.

For the **BONUS — Texture Shading**, I added image-based surface textures combined with the existing lighting model.

### Implemented Features

- Barycentric Coordinates and Perspective-Correct Interpolation.
- Lighting: ambient, diffuse, and specular reflection.
- Flat, Gouraud, and Phong Shading.
- Depth Material: grayscale depth visualization and corrected depth calculation.
- Camera Control: WASD and QE movement carried over from Lab 3.
- **BONUS — Texture Shading: UV interpolation, texture sampling, and Phong lighting.**

## 2. Implementation

### 1. Barycentric Coordinates

In `barycentric()` in `util.pde`, I first perform the Perspective Divide on the triangle vertices. I then use signed area ratios obtained from 2D cross products to calculate the three weights.

```text
α = Area(PBC) / Area(ABC)
β = Area(APC) / Area(ABC)
γ = 1 - α - β
```

The weights sum to one and can be used to interpolate vertex attributes. Degenerate triangles and zero w values produce invalid weights that are skipped during rendering.

### 2. Perspective-Correct Interpolation

Perspective projection changes the apparent distance ratios between points. To interpolate world-space attributes correctly, I keep the original w values, divide each screen-space barycentric weight by its corresponding w, and normalize the results again.

```text
a = α / wA
b = β / wB
c = γ / wC

α' = a / (a + b + c)
β' = b / (a + b + c)
γ' = c / (a + b + c)

P_attr = α' × A_attr + β' × B_attr + γ' × C_attr
```

`GameObject.Draw()` uses `interpolation()` to interpolate the attributes returned by the Vertex Shader before passing them to the Fragment Shader. Post-divide depth is calculated separately using the plane equation rather than the corrected weights.

### 3. Lighting Model

I added `calculateLighting()` in `ColorShader.pde` so that all three shading methods and Texture Shading can share the same lighting calculation in World Space.

```text
I = Iambient + Idiffuse + Ispecular
Iambient  = Ia × Ka × albedo
Idiffuse  = Ip × Kd × max(0, N · L) × albedo
R         = 2(N · L)N - L
Ispecular = Ip × Ks × max(0, R · V)^m
```

`Ia` is the ambient RGB intensity, and `Ip` is the point light RGB multiplied by its intensity. `N` is the surface normal, `L` points toward the light, `V` points toward the camera, and `R` is the ideal reflection direction. RGB multiplication is component-wise. Specular reflection is skipped when `N · L <= 0`. Finally, `outputColor()` clamps RGB values to the range 0–1.

The current implementation uses ambient light and one point light without distance attenuation.

### 4. Flat Shading

In `FlatVertexShader`, I transform the three vertices into World Space and calculate the triangle center and face normal:

```text
P = (A + B + C) / 3
N = normalize((B - A) × (C - A))
```

Lighting is evaluated once per triangle. The same color is assigned to all three vertices, so interpolation produces a constant color across the triangle.

### 5. Gouraud Shading

In `GouraudVertexShader`, I calculate the world-space position, normal, and lighting at each vertex. The resulting RGB colors are interpolated, and the Fragment Shader outputs the interpolated color. This creates smoother shading than Flat Shading, but highlights inside a triangle may not be captured fully.

### 6. Phong Shading

`PhongVertexShader` passes world-space positions and normals to the rasterizer. After interpolation, `PhongFragmentShader` normalizes the interpolated normal through the shared lighting function and evaluates lighting for each pixel. This produces finer lighting variations and specular highlights.

| Shading | Lighting evaluated at | Interpolated attributes |
| --- | --- | --- |
| Flat | Triangle center | Identical colors |
| Gouraud | Vertices | RGB colors |
| Phong | Pixels | World-space positions and normals |

I also added `transformNormal()` to handle non-uniform scaling under the current TRS transform. It uses the three axes of the Model Matrix and their squared lengths, equivalent to the inverse-transpose of its linear part for this transform structure.

### 7. Depth Buffer and Depth Visualization

The original Depth Shader displayed the projected Z value directly, making the model difficult to distinguish from the light background. I reused `getDepth()` from Lab 3 to calculate depth from the projected triangle's plane equation. I also moved the Depth Test ahead of attribute interpolation and fragment lighting to avoid unnecessary calculations for occluded pixels.

In `DepthFragmentShader`, I convert projected depth to linear depth before mapping it to grayscale:

```text
depth = n × f / (f - z × (f - n))
gray  = clamp((depth - n) / (100 - n), 0, 1)
```

`n` and `f` are the camera's near and far plane distances. The value 100 is a chosen visualization limit and does not change the actual Z-Buffer comparison.

### 8. Camera and Inspector

Keyboard movement now updates `main_camera.transform.position`, using the same position as the Inspector. I also corrected the displayed Material name and RGB initialization when selecting an object, and preserved the object's RGB when switching materials.

## 3. BONUS — Texture Shading

### 1. UV Mapping and Texture Sampling

I load the supplied `data/Textures/checker.png` in `setup()` using `loadImage()` and call `loadPixels()` to access its pixel array. Since the original `cube.obj` has no UV coordinates, I added `cube_texture.obj` with UV coordinates for its six faces.

`TextureVertexShader` extends `PhongVertexShader` and passes UV coordinates along with world-space positions and normals. The existing perspective-correct interpolation is then used to obtain UV coordinates for each pixel.

In `sampleTexture()`, I clamp UV values to 0–1 and map them to image coordinates:

```text
x = round(u × (width - 1))
y = round((1 - v) × (height - 1))
index = y × width + x
```

The OBJ V direction is opposite to the image Y direction, so I use `1 - v`. The current implementation uses nearest-neighbor sampling and converts the sampled RGB values to 0–1.

### 2. Combining Textures with Phong Lighting

In `TextureFragmentShader`, I multiply the sampled texture color by the object's `albedo` component-wise and pass the result to `calculateLighting()`.

```text
Surface Color = Texture Color × Albedo
Final Color = Lighting(World Position, Normal, Surface Color)
```

The textured surface responds to the light position, color, and intensity, and its tint can be adjusted using the object's RGB sliders. If a triangle does not have UV coordinates, the shader uses the original `albedo` for lighting instead of sampling the texture.

### 3. Material Switching

I added `TextureMaterial` in `Material.pde` and extended the switching logic in `Renderer.pde`:

```text
Depth → Flat → Gouraud → Phong → Texture → Depth
```

## 4. Implementation Process and AI Usage

I started with my Lab 3 implementation and reviewed the lecture notes on lighting and the three shading methods. I used ChatGPT's explanations of formulas and code examples to help implement barycentric coordinates, perspective-correct interpolation, and Texture Shading.

During implementation, I encountered a startup error, non-working camera controls, depth colors that were too close to the background, and inconsistent Material labels. I referred to ChatGPT's suggested fixes, integrated them into the provided template, and tested the models, light settings, and Material switching in Processing. For the BONUS, I also used ChatGPT's code examples for UV sampling, shaders, and Material integration, then verified the results visually. ChatGPT also helped organize the test results and prepare this README.

## 5. How to Run

1. Open `HW4.pde` in Processing 4 (Java Mode) and click Run. Keep the other `.pde` files and `data/` folder together.
2. Click the cube icon in the upper-left corner and load an OBJ model from `data/Meshes/`.
3. Select the object in the Hierarchy. Adjust Position, Rotation, Scale, and Color in the Inspector, or click the Material button to switch rendering modes.
4. Select Light to adjust its position, RGB, and intensity. To demonstrate Texture Shading, load `cube_texture.obj` and switch to `TextureMaterial`.

| Key | Action |
| --- | --- |
| W / S | Move camera forward / backward |
| A / D | Move camera left / right |
| Q / E | Move camera up / down |

Movement follows the world coordinate axes. The movement vector is normalized to prevent faster diagonal movement.

## 6. Results

### 1. Three Shading Methods

Flat Shading shows constant colors within individual triangles. Gouraud Shading produces smooth color gradients, while Phong Shading shows a distinct specular highlight. These screenshots were taken during different test operations, so light settings, colors, and viewpoints are not necessarily identical. The Flat example is identified by its appearance because Light was selected at the time.

| Flat Shading (visual identification) | Gouraud Shading | Phong Shading |
| --- | --- | --- |
| ![Flat](screenshots/04_flat.png) | ![Gouraud](screenshots/08_gouraud.png) | ![Phong](screenshots/01_phong.png) |

### 2. Depth Material

I changed the cube's Z position. The closer cube appears darker, while the farther cube is smaller and has a lighter grayscale value.

| Near | Far |
| --- | --- |
| ![Depth near](screenshots/11_depth_near.png) | ![Depth far](screenshots/12_depth_far.png) |

### 3. Lighting — Ambient Light and Red Light

When intensity is set to zero, the diffuse and specular terms disappear and only ambient lighting remains. Setting the light RGB to (1, 0, 0) and increasing intensity produces red illumination on the lit surfaces.

| Intensity = 0 | Red light |
| --- | --- |
| ![Ambient only](screenshots/09_ambient_only.png) | ![Red light](screenshots/10_red_light.png) |

### 4. BONUS — Texture Shading

I compared PhongMaterial and TextureMaterial using the same `cube_texture.obj` with the same position, rotation, and scale. The textured cube displays a colored grid while retaining lighting and highlights.

| Phong Material | Texture Material |
| --- | --- |
| ![Phong](screenshots/01_phong.png) | ![Texture](screenshots/02_texture.png) |

The texture remains attached to the surface when the model rotates or the viewpoint changes.

| Model rotation | Viewpoint and distance change |
| --- | --- |
| ![Texture rotation](screenshots/05_texture_rotation.png) | ![Texture camera](screenshots/06_texture_camera.png) |

Changing the object's RGB adjusts the texture tint. Switching the UV-less `bunny.obj` to TextureMaterial falls back to ordinary lighting.

| Texture tint | Model without UV coordinates |
| --- | --- |
| ![Texture tint](screenshots/07_texture_tint.png) | ![No UV fallback](screenshots/13_texture_no_uv.png) |

### 5. Non-uniform Scaling and Multiple Objects

I set the cube scale to (0.1, 2.025, 3) and observed the lighting result. I also loaded two cubes and a bunny to observe rendering and occlusion with multiple objects.

![Nonuniform scale](screenshots/14_nonuniform_scale.png)

| Multiple objects | Changed viewpoint |
| --- | --- |
| ![Multiple objects](screenshots/15_multiple_objects.png) | ![Multiple objects view](screenshots/16_multiple_objects_view.png) |

These are visual tests. I have not separately verified numerical perspective-correct weights, depth invariance under reversed draw order, or all near-plane clipping cases. The texture implementation uses a fixed image and nearest-neighbor sampling, without bilinear filtering or normal mapping.

## 7. References

- Lecture notes: Normal Vector, Z-Buffer, Lighting, and Flat / Gouraud / Phong Shading.
- [Computer Graphics Lab 4 assignment instructions](https://hackmd.io/@lab31718/ncu-cg/%2FqDroxBhZReCDMGJJO3z2Lg)
- Provided Processing Lab 4 template, OBJ models, and texture images.
