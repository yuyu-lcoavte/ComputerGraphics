// 將向量轉換成單位向量
Vector3 safeUnit(Vector3 v) {
    if (v.near_zero()) {
        return new Vector3(0, 0, 0);
    }

    return v.unit_vector();
}

// 計算環境光、漫反射與鏡面反射
Vector3 calculateLighting(
    Vector3 position,
    Vector3 normal,
    Vector3 albedo,
    Vector3 Ka,
    float Kd,
    float Ks,
    float m
) {
    Light light = basic_light;
    Camera cam = main_camera;

    // 計算法向量、光線向量與觀察向量
    Vector3 N = safeUnit(normal);

    Vector3 L = safeUnit(
        light.transform.position.sub(position)
    );

    Vector3 V = safeUnit(
        cam.transform.position.sub(position)
    );

    // 光源顏色與強度
    Vector3 lightColor =
        light.light_color.mult(light.intensity);

    // Ambient
    Vector3 ambient = AMBIENT_LIGHT
        .product(Ka)
        .product(albedo);

    // Diffuse
    float ndotl = max(0, Vector3.dot(N, L));

    Vector3 diffuse = lightColor
        .mult(Kd * ndotl)
        .product(albedo);

    // Specular
    Vector3 specular = new Vector3(0, 0, 0);

    if (ndotl > 0) {
        Vector3 R = N.mult(2.0f * ndotl).sub(L);

        float spec = pow(
            max(0, Vector3.dot(R, V)), m
        );

        specular = lightColor.mult(Ks * spec);
    }

    // 合併三種光照
    return ambient.add(diffuse).add(specular);
}

Vector4 outputColor(Vector3 c) {
    return new Vector4(
        constrain(c.x, 0, 1),
        constrain(c.y, 0, 1),
        constrain(c.z, 0, 1),
        1.0f
    );
}

// 將物件座標的法向量轉換至世界座標
Vector3 transformNormal(Matrix4 M, Vector3 n) {
    Vector3 X = new Vector3(
        M.m[0], M.m[4], M.m[8]
    );

    Vector3 Y = new Vector3(
        M.m[1], M.m[5], M.m[9]
    );

    Vector3 Z = new Vector3(
        M.m[2], M.m[6], M.m[10]
    );

    Vector3 normal = X.mult(n.x / X.length_squared())
        .add(Y.mult(n.y / Y.length_squared()))
        .add(Z.mult(n.z / Z.length_squared()));

    return safeUnit(normal);
}

public class PhongVertexShader extends VertexShader {
    Vector4[][] main(Object[] attribute, Object[] uniform) {
        Vector3[] aVertexPosition = (Vector3[]) attribute[0];
        Vector3[] aVertexNormal = (Vector3[]) attribute[1];
        Matrix4 MVP = (Matrix4) uniform[0];
        Matrix4 M = (Matrix4) uniform[1];
        Vector4[] gl_Position = new Vector4[3];
        Vector4[] w_position = new Vector4[3];
        Vector4[] w_normal = new Vector4[3];

        for (int i = 0; i < gl_Position.length; i++) {
            gl_Position[i] = MVP.mult(aVertexPosition[i].getVector4(1.0));
            w_position[i] = M.mult(aVertexPosition[i].getVector4(1.0));
            w_normal[i] = transformNormal(
                M, aVertexNormal[i]
            ).getVector4(0.0f);
        }

        Vector4[][] result = { gl_Position, w_position, w_normal };

        return result;
    }
}

public class PhongFragmentShader extends FragmentShader {
    // TODO HW4
    // In this section, we have passed in all the variables you need.
    // Please use these variables to calculate the result of Phong shading
    // for that point and return it to GameObject for rendering
    Vector4 main(Object[] varying) {
        Vector3 position = (Vector3) varying[0];
        Vector3 w_position = (Vector3) varying[1];
        Vector3 w_normal = (Vector3) varying[2];
        Vector3 albedo = (Vector3) varying[3];
        Vector3 kdksm = (Vector3) varying[4];
        Vector3 Ka = (Vector3) varying[5];

        // 使用內插後的位置與法向量計算光照
        Vector3 c = calculateLighting(
            w_position,
            w_normal,
            albedo,
            Ka,
            kdksm.x,
            kdksm.y,
            kdksm.z
        );
        return outputColor(c);
    }
}

public class FlatVertexShader extends VertexShader {
    // TODO HW4
    // Here you have to complete Flat shading.
    // We have instantiated the relevant Material, and you may be missing some
    // variables.
    // Please refer to the templates of Phong Material and Phong Shader to complete
    // this part.

    // Note: Here the first variable must return the position of the vertex.
    // Subsequent variables will be interpolated and passed to the fragment shader.
    // The return value must be a Vector4.
    Vector4[][] main(Object[] attribute, Object[] uniform) {
        Vector3[] aVertexPosition =
            (Vector3[]) attribute[0];

        Matrix4 MVP = (Matrix4) uniform[0];
        Matrix4 M = (Matrix4) uniform[1];
        Vector3 albedo = (Vector3) uniform[2];
        Vector3 Ka = (Vector3) uniform[3];
        Vector3 kdksm = (Vector3) uniform[4];

        Vector4[] gl_Position = new Vector4[3];
        Vector4[] vertexColor = new Vector4[3];

        // 轉換至世界座標
        Vector3 A = M.mult(
            aVertexPosition[0].getVector4(1.0f)
        ).xyz();

        Vector3 B = M.mult(
            aVertexPosition[1].getVector4(1.0f)
        ).xyz();

        Vector3 C = M.mult(
            aVertexPosition[2].getVector4(1.0f)
        ).xyz();

        // 計算三角形中心與法向量
        Vector3 center = A.add(B).add(C)
            .mult(1.0f / 3.0f);

        Vector3 normal = safeUnit(
            Vector3.cross(B.sub(A), C.sub(A))
        );

        // 整個三角形只計算一次光照
        Vector3 c = calculateLighting(
            center,
            normal,
            albedo,
            Ka,
            kdksm.x,
            kdksm.y,
            kdksm.z
        );

        for (int i = 0; i < 3; i++) {
            gl_Position[i] = MVP.mult(
                aVertexPosition[i].getVector4(1.0f)
            );

            // 三個頂點使用相同顏色
            vertexColor[i] = c.getVector4(1.0f);
        }

        Vector4[][] result = {
            gl_Position,
            vertexColor
        };

        return result;
    }
}

public class FlatFragmentShader extends FragmentShader {
    Vector4 main(Object[] varying) {
        Vector3 position = (Vector3) varying[0];
        // TODO HW4
        // Here you have to complete Flat shading.
        // We have instantiated the relevant Material, and you may be missing some
        // variables.
        // Please refer to the templates of Phong Material and Phong Shader to complete
        // this part.

        // Note : In the fragment shader, the first 'varying' variable must be its
        // screen position.
        // Subsequent variables will be received in order from the vertex shader.
        // Additional variables needed will be passed by the material later.

        Vector3 vertexColor = (Vector3) varying[1];
        return outputColor(vertexColor);
    }
}

public class GouraudVertexShader extends VertexShader {
    // TODO HW4
    // Here you have to complete Gouraud shading.
    // We have instantiated the relevant Material, and you may be missing some
    // variables.
    // Please refer to the templates of Phong Material and Phong Shader to complete
    // this part.

    // Note: Here the first variable must return the position of the vertex.
    // Subsequent variables will be interpolated and passed to the fragment shader.
    // The return value must be a Vector4.
    Vector4[][] main(Object[] attribute, Object[] uniform) {
        Vector3[] aVertexPosition =
            (Vector3[]) attribute[0];

        Vector3[] aVertexNormal =
            (Vector3[]) attribute[1];

        Matrix4 MVP = (Matrix4) uniform[0];
        Matrix4 M = (Matrix4) uniform[1];
        Vector3 albedo = (Vector3) uniform[2];
        Vector3 Ka = (Vector3) uniform[3];
        Vector3 kdksm = (Vector3) uniform[4];

        Vector4[] gl_Position = new Vector4[3];
        Vector4[] vertexColor = new Vector4[3];

        for (int i = 0; i < 3; i++) {
            // 計算投影座標
            gl_Position[i] = MVP.mult(
                aVertexPosition[i].getVector4(1.0f)
            );

            // 計算頂點的世界座標
            Vector3 w_position = M.mult(
                aVertexPosition[i].getVector4(1.0f)
            ).xyz();

            // 計算頂點的世界座標法向量
            Vector3 w_normal = transformNormal(
                M, aVertexNormal[i]
            );

            // 每個頂點各自計算光照
            Vector3 c = calculateLighting(
                w_position,
                w_normal,
                albedo,
                Ka,
                kdksm.x,
                kdksm.y,
                kdksm.z
            );

            vertexColor[i] = c.getVector4(1.0f);
        }

        Vector4[][] result = {
            gl_Position,
            vertexColor
        };

        return result;
    }
}

public class GouraudFragmentShader extends FragmentShader {
    Vector4 main(Object[] varying) {
        Vector3 position = (Vector3) varying[0];
        Vector3 vertexColor = (Vector3) varying[1];
        // TODO HW4
        // Here you have to complete Gouraud shading.
        // We have instantiated the relevant Material, and you may be missing some
        // variables.
        // Please refer to the templates of Phong Material and Phong Shader to complete
        // this part.

        // Note : In the fragment shader, the first 'varying' variable must be its
        // screen position.
        // Subsequent variables will be received in order from the vertex shader.
        // Additional variables needed will be passed by the material later.

        return outputColor(vertexColor);
    }
}

// 根據 UV 座標取得紋理顏色
Vector3 sampleTexture(PImage tex, Vector3 uv) {

    // 圖片不存在時使用白色
    if (tex == null || tex.width <= 0 || tex.height <= 0) {
        return new Vector3(1, 1, 1);
    }

    float u = constrain(uv.x, 0, 1);
    float v = constrain(uv.y, 0, 1);

    // 將 UV 轉換成圖片像素座標
    int x = round(u * (tex.width - 1));
    int y = round((1.0f - v) * (tex.height - 1));

    // 取得圖片顏色
    int c = tex.pixels[y * tex.width + x];

    // 將 RGB 轉換至 0~1
    float r = red(c) / 255.0f;
    float g = green(c) / 255.0f;
    float b = blue(c) / 255.0f;

    return new Vector3(r, g, b);
}

public class TextureVertexShader extends PhongVertexShader {

    Vector4[][] main(Object[] attribute, Object[] uniform) {

        Vector3[] aVertexUV = (Vector3[]) attribute[2];

        // 沿用 Phong 的座標與法向量轉換
        Vector4[][] phongResult =
            super.main(attribute, uniform);

        Vector4[] textureUV = new Vector4[3];

        // 確認三個頂點都有 UV 座標
        boolean hasUV = aVertexUV != null
            && aVertexUV.length == 3;

        if (hasUV) {
            for (int i = 0; i < 3; i++) {
                if (aVertexUV[i] == null) {
                    hasUV = false;
                    break;
                }
            }
        }

        for (int i = 0; i < 3; i++) {

            if (hasUV) {
                textureUV[i] = new Vector4(
                    aVertexUV[i].x,
                    aVertexUV[i].y,
                    1.0f,
                    0.0f
                );
            } else {
                textureUV[i] = new Vector4(0, 0, 0, 0);
            }
        }

        Vector4[][] result = {
            phongResult[0],
            phongResult[1],
            phongResult[2],
            textureUV
        };

        return result;
    }
}

public class TextureFragmentShader extends FragmentShader {

    Vector4 main(Object[] varying) {

        Vector3 position = (Vector3) varying[0];
        Vector3 w_position = (Vector3) varying[1];
        Vector3 w_normal = (Vector3) varying[2];
        Vector3 uv = (Vector3) varying[3];

        Vector3 albedo = (Vector3) varying[4];
        Vector3 kdksm = (Vector3) varying[5];
        Vector3 Ka = (Vector3) varying[6];

        PImage tex = (PImage) varying[7];

        Vector3 surfaceColor = albedo;

        // 有 UV 時，取得紋理顏色
        if (uv.z > 0.5f) {
            Vector3 texColor = sampleTexture(tex, uv);

            surfaceColor = texColor.product(albedo);
        }

        // 使用紋理顏色計算 Phong Lighting
        Vector3 c = calculateLighting(
            w_position,
            w_normal,
            surfaceColor,
            Ka,
            kdksm.x,
            kdksm.y,
            kdksm.z
        );

        return outputColor(c);
    }
}
