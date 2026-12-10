import javax.swing.JFileChooser;
import javax.swing.filechooser.FileNameExtensionFilter;

public Vector4 renderer_size;
static public float GH_FOV = 45.0f;
static public float GH_NEAR_MIN = 1e-3f;
static public float GH_NEAR_MAX = 1e-1f;
static public float GH_FAR = 1000.0f;
static public Vector3 AMBIENT_LIGHT = new Vector3(0.3, 0.3, 0.3);

public boolean debug = false;

public float[] GH_DEPTH;
public PImage renderBuffer;
// BONUS：紋理圖片
PImage bonusTexture;

Engine engine;
Camera main_camera;
Vector3 cam_position;
Vector3 lookat;

Light basic_light;

boolean moveW = false;
boolean moveS = false;
boolean moveA = false;
boolean moveD = false;
boolean moveQ = false;
boolean moveE = false;

void setup() {
    size(1000, 600);
    // 讀取紋理圖片
    bonusTexture = loadImage("Textures/checker.png");
    
    if (bonusTexture != null) {
        bonusTexture.loadPixels();
    }
    renderer_size = new Vector4(20, 50, 520, 550);

    lookat = new Vector3(0, 0, 0);
    setDepthBuffer();
    main_camera = new Camera();
    cam_position = new Vector3(0, 0, -50);
    engine = new Engine();
    engine.renderer.addGameObject(basic_light);
    engine.renderer.addGameObject(main_camera);

}

void setDepthBuffer(){
    renderBuffer = new PImage(int(renderer_size.z - renderer_size.x) , int(renderer_size.w - renderer_size.y));
    GH_DEPTH = new float[int(renderer_size.z - renderer_size.x) * int(renderer_size.w - renderer_size.y)];
    for(int i = 0 ; i < GH_DEPTH.length;i++){
        GH_DEPTH[i] = 1.0;
        renderBuffer.pixels[i] = color(1.0*250);
    }
}

void draw() {
    background(255);

    engine.run();
    cameraControl();
}

String selectFile() {
    JFileChooser fileChooser = new JFileChooser();
    fileChooser.setCurrentDirectory(new File("."));
    fileChooser.setFileSelectionMode(JFileChooser.FILES_ONLY);
    FileNameExtensionFilter filter = new FileNameExtensionFilter("Obj Files", "obj");
    fileChooser.setFileFilter(filter);

    int result = fileChooser.showOpenDialog(null);
    if (result == JFileChooser.APPROVE_OPTION) {
        String filePath = fileChooser.getSelectedFile().getAbsolutePath();
        return filePath;
    }
    return "";
}

void cameraControl() {
    // TODO HW3 (Optional)
    // You can write your own camera control function here.
    // Use setPositionOrientation(Vector3 position,Vector3 lookat) to modify the
    // ViewMatrix.
    // Hint : Use keyboard event and mouse click event to change the position of the
    // camera.

    // 使用鍵盤控制相機移動
    float speed = 0.1f;

    float dx = 0;
    float dy = 0;
    float dz = 0;

    // 前後移動
    if (moveW) dz += 1;
    if (moveS) dz -= 1;

    // 左右移動
    if (moveA) dx -= 1;
    if (moveD) dx += 1;

    // 上下移動
    if (moveQ) dy += 1;
    if (moveE) dy -= 1;

    // 將按鍵轉換成移動向量
    Vector3 movement = new Vector3(dx, dy, dz);

    if (!movement.near_zero()) {
        // 避免同時按兩個方向時速度變快
        movement.normalize();
        movement = movement.mult(speed);

        // 更新相機位置
        main_camera.transform.position =
            main_camera.transform.position.add(movement);

        // 如果 Inspector 選取的是相機，同步更新 Slider
        if (engine.inspector.gameObject == main_camera) {
            engine.inspector.position_slider[0]
                .setValue(main_camera.transform.position.x);

            engine.inspector.position_slider[1]
                .setValue(main_camera.transform.position.y);

            engine.inspector.position_slider[2]
                .setValue(main_camera.transform.position.z);
        }
    }

    // 更新 View Matrix
    main_camera.setPositionOrientation();
}


void keyPressed() {
    char k = Character.toLowerCase(key);

    if (k == 'w') moveW = true;
    if (k == 's') moveS = true;
    if (k == 'a') moveA = true;
    if (k == 'd') moveD = true;
    if (k == 'q') moveQ = true;
    if (k == 'e') moveE = true;
}

void keyReleased() {
    char k = Character.toLowerCase(key);

    if (k == 'w') moveW = false;
    if (k == 's') moveS = false;
    if (k == 'a') moveA = false;
    if (k == 'd') moveD = false;
    if (k == 'q') moveQ = false;
    if (k == 'e') moveE = false;
}
