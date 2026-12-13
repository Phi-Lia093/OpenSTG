# 06 · 渲染与图形

## 1. 总体思路

原版是 Direct3D 8 固定管线。这个工程没有把绘制重写成"现代 GL 渲染器"，而是**保留 D3D8 的设备模型**：

```
游戏代码（AnmManager / Gui / Stage / ScreenEffect）
        │  只认 D3D8 概念：变换矩阵、纹理阶段、渲染状态、RHW/TnL 顶点、DrawPrimitive
        ▼
ZunGraphics   （纯虚接口，src/render/ZunGraphics.hpp）
        ▼
GLGraphics    （唯一实现，src/render/GL.cpp，OpenGL 3.3 core）
```

好处：几百处绘制代码不用改，行为与 2003 年一致；代价：GL 层要用着色器**模拟**固定功能。

`ZunGraphics` 的枚举就是 D3D 概念的改名版：`DEPTH_FUNC_LEQUAL/ALWAYS`、`COLOR_OP_MODULATE/ADD/REPLACE/DISABLE`、`TEX_ARG_DIFFUSE/TEXTURE/TFACTOR`、`BLEND_ALPHA/ONE/NONE`、`PRIM_TRIANGLE_STRIP/TRIANGLES/FAN`、`PIXEL_*`、`MATRIX_MODEL/VIEW/PROJECTION/TEXTURE`。`RendererType` 只有一个成员（GL），`g_RenderingBackends` 只有一项。

## 2. 初始化

`GLGraphics::Init`（`src/render/GL.cpp:186-394`）：

1. 创建 GL 上下文（SDL3 的窗口属性只把窗口标记为 GL-capable，上下文要显式建）；
2. `ThGlLoadFunctions()`：Windows 的 `opengl32.dll` 只导出 OpenGL 1.1，所以 1.1 以上的入口点全部用 `SDL_GL_GetProcAddress` 运行时解析，声明为 `th_*` 函数指针（避免和真实符号冲突），再用宏 alias 回 `gl*`，调用点看起来像普通 GL。任何指针缺失就视为"驱动没给 3.3 core"，初始化失败；
3. 按 `GameRenderScale()` 建**离屏 FBO**：颜色纹理 `RGBA8` + 深度模板 renderbuffer，尺寸是 640×480 × 整数倍；
4. 建单位四边形 VAO/VBO（给 `DrawPrimitive` 用）；
5. 交换间隔先 adaptive 后 1；
6. 编译两个着色器程序（主程序 + blit 程序）；
7. 建 **3 个 1 MiB 动态 VBO** 组成的环，每帧轮换。

窗口在 `GameWindow::CreateGameWindow` 里创建：请求桌面 OpenGL 3.3 core、alpha=0、`640*scale × 480*scale` 或全屏。

## 3. 着色器

### 3.1 主程序（GLSL 330 core）

顶点阶段按 `u_ScreenSpace` 分两种：

- **屏幕空间**（精灵、HUD）：坐标先吸附到渲染像素网格（防接缝），再按 `u_Viewport` 归一化到 `[-1,1]`，z 直接透传；
- **世界空间**（关卡几何、billboard）：`gl_Position = u_Proj · u_View · u_Model · p`，UV 乘 `u_TextureMatrix`（模拟 `D3DTS_TEXTURE0`），雾坐标用视空间距离。

片元阶段模拟固定功能：

| 输入 | 模拟的 D3D 状态 |
| --- | --- |
| `u_UseTexture` | 是否采样纹理 |
| `u_TexArg` | `D3DTA_DIFFUSE`(0) / `D3DTA_TEXTURE`(1) / `D3DTA_TFACTOR`(2) |
| `u_ColorOpRgb` / `u_ColorOpAlpha` | `D3DTSS_COLOROP`/`ALPHAOP`：MODULATE / ADD(clamp) / REPLACE_TEXTURE / REPLACE_ARG(=DISABLE) |
| `u_AlphaTest` / `u_AlphaRef` | `discard` 模拟 alpha test（GL 3.3 core 没有固定 alpha test） |
| `u_FogColor/Near/Far` | 线性雾：`mix(fogColor, color, clamp((far-d)/(far-near)))` |
| `v_Color` | 顶点色，按 D3DCOLOR `0xAARRGGBB` 存储，shader 里从 `bgra` swizzle 回 RGBA |

混合、深度测试、深度写入仍走 GL 状态：blendMode 0 → `SRC_ALPHA/ONE_MINUS_SRC_ALPHA`，非 0 → 加色 `ONE/ONE`；深度 `LEQUAL` 或 `ALWAYS`。矩阵是行主序 + 行向量（DirectX 风格），上传时 `glUniformMatrix4fv(..., GL_FALSE, ...)`，正好与 GLSL 列向量乘法等价。

### 3.2 blit 程序

`SwapBuffers` 用：不绑 VBO，用 `gl_VertexID` 生成一个全屏三角形，采样 FBO 颜色纹理，画到默认帧缓冲；黑边由 `glClear` 清窗口 + letterbox 矩形保证。

## 4. 顶点布局、批处理与状态缓存

`AnmManager` 是主要绘制者：每个精灵 2 个三角形（6 顶点）写进 CPU 顶点数组，遇到纹理或渲染状态变化就 `Flush()` → 一次 `DrawPrimitiveUP(PRIM_TRIANGLES, sprites*2, ...)`。`GLGraphics` 按**结构体大小**（即步长）选择 VAO：

| stride | 结构 | 场景 |
| --- | --- | --- |
| 28 B | `VertexTex1DiffuseXyzrhw`（pos, w, diffuse, uv） | 屏幕空间 + 纹理（精灵/HUD） |
| 24 B | `VertexTex1DiffuseXyz`（pos, diffuse, uv） | 世界空间 + 纹理（关卡） |
| 20 B | `VertexDiffuseXyzrhw`（pos, w, diffuse） | 屏幕空间无纹理（纯色四边形） |

`DrawPrimitiveUP` 把顶点 `glBufferSubData` 进当前 VBO 环位，计算 `firstVertex`，只更新脏的 uniform，然后一次 `glDrawArrays`。`DrawPrimitive`（非 UP，用于 `AnmManager::Draw3` 的世界空间 billboard）画共享的单位四边形 VAO。

状态缓存 `CachedState` 只跟踪**会频繁重复**的项：矩阵、雾、视口、颜色操作、纹理参数、纹理因子、alpha test，加上当前步长/VAO；每帧 `BeginFrame` 和 `SwapBuffers` 末尾失效。深度函数/深度写入/混合函数/清屏颜色不缓存，每次直接调 GL。

## 5. 分辨率：640×480 坐标 → 任意窗口

设计目标：**游戏坐标永远是 640×480**，所有碰撞、菜单位置、脚本数值不变；只是把画面画进更大的缓冲再缩放显示。

- `GameRenderScale()`（`GameWindow.cpp:27-48`）返回整数倍：`TH07_RENDER_SCALE` 环境变量优先，否则按配置里的 `resolution` 查 `{1,2,3,4,6}`，越界回退 2×；
- 窗口 = `640*scale × 480*scale`，FBO 同尺寸；
- 屏幕空间顶点的 x/y 先乘 `scale` 吸附到像素网格（修复放大后瓦片接缝的浮点误差），再归一化；
- `SetViewport` 把逻辑视口（640×480 或游戏区 384×448）按倍数映射成 `glViewport`，带 y 翻转；
- `SwapBuffers` 按窗口宽高比计算 4:3 的 letterbox/pillarbox 矩形（横屏时左右加黑边），绘制 FBO 纹理。

另有两处纹理精度修正（旧 `RESOLUTION.md` 有完整复盘）：UV 每边内缩半个 texel（避免线性过滤采到相邻/回绕行），世界空间 billboard 走矩阵。

## 6. 纹理

- 只有一条实际路径：所有图片经 SDL_image（`IMG_Load_IO`，内存流）解码后统一转成 `SDL_PIXELFORMAT_RGBA32` 再上传；`SetTextureImage` 里 16-bit/RGB 分支是死代码（配置项 `use16BitTextures` 只被记录）；
- 采样 `LINEAR`、包装 `REPEAT`（滚动背景依赖 repeat）；
- 无 mipmap；
- 纹理名与 UV：`AnmManager::LoadSprite` 从 entry 的 `rect`/`cols`/`rows` 算 UV，并内缩半 texel；`AnmVm` 的 `drawType`/`angle` 等决定旋转/翻转矩阵。

## 7. 文本的两条路径

1. **点阵字体**（`AsciiManager`）：字形来自 `assets/anm/ascii` 的精灵表（8×8/16×16 网格），每个字符一次 `DrawNoRotation`；数字/菜单/表格/HUD 全部走它。256 条字符串槽，绘制时按 GUI/非 GUI 分组切换视口，最后统一 flush。
2. **TrueType 烘焙**（`TextHelper`）：对话、菜单标题/说明、符卡名、ED 文本等 ANM VM 的纹理区域是空白矩形，运行时用 SDL_ttf 把文字画成一张 surface，再 `SetTextureSubImage` 写进该 VM 的纹理。细节：字号 = `fontHeight*2-2`（2 倍超采样）、`TTF_RenderText_Blended`、黑/白描边由 4 次偏移 blit 合成、`InvertAlpha` 做渐变、最后 `SDL_StretchSurface` 缩到目标尺寸。`TextHelper` 会把不是合法 UTF-8 的串按 Shift-JIS 转换（`support/sj2utf8`）。

字体来自嵌入 exe 的 `msgothic.ttc`（`EmbeddedAssets::OpenFontStream`），构建时没有嵌入才回退到 exe 旁文件。

## 8. 截图

两条独立路径：

- **用户截图**：`Present()` 后检查截图键，创建 `snapshot/`，找第一个空闲的 `snapshot/thNNN.bmp`，`ReadPixels` 读**游戏 FBO**（不是窗口），包成 `SDL_Surface` 存 BMP。`ReadPixels` 负责 GL 左下原点与 BMP 左上原点的翻转。
- **暂停菜单背景**：`AnmManager::CreateScreenshotTexture` + `TakeScreenshot` 把游戏区截图上传到纹理槽 4；`TakeScreenshotIfRequested` 定义在 `main.cpp`（历史遗留），在 update 阶段调用，读的是上一帧已完成的 FBO。

## 9. 性能与已知问题

- **每状态变化即 flush**：继承自原版的"状态变了就提交"模式，draw call 多但行为稳；3 个 VBO 环 + orphaning 避免 GPU 等待。
- **`Draw3` + `noVertexBuffers` 的纹理因子陈旧**：`Draw3` 在无顶点缓冲路径下不刷新 `u_TextureFactor`，颜色可能沿用上一批（`AnmManager.cpp` 的 `SetRenderStateForVm` 只在 VB 分支设置）。
- **20 字节步长缓存冲突**：`RenderVertexInfo`（单位四边形）恰好也是 20 B，和 `VertexDiffuseXyzrhw` 同 stride；uniform 缓存只按 stride 判脏，理论上可能跳过 `u_ScreenSpace`/`u_UseTexture` 的更新。实际被 `ScreenEffect::DrawSquare` 先 `Flush()` 掩盖，但属于潜在 bug。
- **未使用但已解析的 GL 函数**：`glBlendFuncSeparate`、`glGenerateMipmap`。
- **16-bit 纹理路径是死代码**：`colorMode16bit` 只在选项里改配置，渲染层永远 RGBA32。
- `TH07_RENDER_SCALE` 是唯一仍有效的调试环境变量（1–8 倍）。
