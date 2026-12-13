#pragma once

// The renderer: desktop OpenGL 3.3 core, on every platform.
//
// The upstream port used OpenGL ES so it could also reach Android, iOS and the web. Those
// targets are gone; this build uses desktop OpenGL, so the shaders are GLSL 3.30 core with
// no precision qualifiers.
//
// **No platform header is included here.** That is deliberate and worth keeping: the
// program includes no OS API, which is what lets one source tree build against any
// toolchain. On Windows, opengl32.dll exports only OpenGL 1.1, so every entry point beyond
// that is resolved at runtime through SDL_GL_GetProcAddress; on Linux the same code works
// because the pointers are filled the same way. The declarations and the tokens the 1.1
// header lacks are below, GL.cpp defines the pointers and fills them in once the context
// exists.
//
// SDL's own <SDL3/SDL_opengl.h> pulls in <windows.h> on Windows unless APIENTRY is already
// defined (see that header's `#if defined(_WIN32) && !defined(APIENTRY)` guard). Defining
// it here keeps the Windows headers out of this program entirely.
//
// It must be spelled `__stdcall`, not left empty. APIENTRY is the calling convention every
// GL entry point uses, and the driver's functions are `__stdcall` on 32-bit Windows; with
// APIENTRY empty, APIENTRYP becomes a plain cdecl pointer and each call corrupts the stack.
// The symptom is a crash inside the driver (observed on the 32-bit Intel ICD) rather than a
// link error, which is why the distinction is worth this comment.
#if defined(_WIN32) && !defined(__x86_64__)
#if !defined(APIENTRY)
#define APIENTRY __stdcall
#endif
#else
#if !defined(APIENTRY)
#define APIENTRY
#endif
#endif

#include <SDL3/SDL_log.h>
#include <SDL3/SDL_opengl.h>
#include <SDL3/SDL_video.h>
#include <cstring>

#include "core/inttypes.hpp"
#include "render/ZunGraphics.hpp"
#include "script/AnmManager.hpp"

// Tokens the 1.1 header is missing. Values are from the OpenGL registry. Every one is
// guarded: SDL's glext header, which is dragged in by SDL_opengl.h, already defines many of
// them, and redefining a macro with a different value is an error while redefining it with
// the same value is at best noise.
#ifndef GL_ARRAY_BUFFER
#define GL_ARRAY_BUFFER 0x8892
#endif
#ifndef GL_ELEMENT_ARRAY_BUFFER
#define GL_ELEMENT_ARRAY_BUFFER 0x8893
#endif
#ifndef GL_STREAM_DRAW
#define GL_STREAM_DRAW 0x88E0
#endif
#ifndef GL_STATIC_DRAW
#define GL_STATIC_DRAW 0x88E4
#endif
#ifndef GL_DYNAMIC_DRAW
#define GL_DYNAMIC_DRAW 0x88E8
#endif
#ifndef GL_FRAGMENT_SHADER
#define GL_FRAGMENT_SHADER 0x8B30
#endif
#ifndef GL_VERTEX_SHADER
#define GL_VERTEX_SHADER 0x8B31
#endif
#ifndef GL_COMPILE_STATUS
#define GL_COMPILE_STATUS 0x8B81
#endif
#ifndef GL_LINK_STATUS
#define GL_LINK_STATUS 0x8B82
#endif
#ifndef GL_INFO_LOG_LENGTH
#define GL_INFO_LOG_LENGTH 0x8B84
#endif
#ifndef GL_TEXTURE0
#define GL_TEXTURE0 0x84C0
#endif
#ifndef GL_TEXTURE1
#define GL_TEXTURE1 0x84C1
#endif
#ifndef GL_CLAMP_TO_EDGE
#define GL_CLAMP_TO_EDGE 0x812F
#endif
#ifndef GL_RGBA8
#define GL_RGBA8 0x8058
#endif
#ifndef GL_BGRA
#define GL_BGRA 0x80E1
#endif
#ifndef GL_UNSIGNED_SHORT_5_5_5_1
#define GL_UNSIGNED_SHORT_5_5_5_1 0x8034
#endif
#ifndef GL_UNSIGNED_SHORT_5_6_5
#define GL_UNSIGNED_SHORT_5_6_5 0x8363
#endif
#ifndef GL_UNSIGNED_SHORT_4_4_4_4
#define GL_UNSIGNED_SHORT_4_4_4_4 0x8033
#endif
#ifndef GL_FRAMEBUFFER
#define GL_FRAMEBUFFER 0x8D40
#endif
#ifndef GL_RENDERBUFFER
#define GL_RENDERBUFFER 0x8D41
#endif
#ifndef GL_COLOR_ATTACHMENT0
#define GL_COLOR_ATTACHMENT0 0x8CE0
#endif
#ifndef GL_DEPTH_ATTACHMENT
#define GL_DEPTH_ATTACHMENT 0x8D00
#endif
#ifndef GL_DEPTH_STENCIL_ATTACHMENT
#define GL_DEPTH_STENCIL_ATTACHMENT 0x821A
#endif
#ifndef GL_FRAMEBUFFER_COMPLETE
#define GL_FRAMEBUFFER_COMPLETE 0x8CD5
#endif
#ifndef GL_DEPTH24_STENCIL8
#define GL_DEPTH24_STENCIL8 0x88F0
#endif
#ifndef GL_FUNC_ADD
#define GL_FUNC_ADD 0x8006
#endif
#ifndef GL_MAX
#define GL_MAX 0x8008
#endif
#ifndef GL_MIN
#define GL_MIN 0x8007
#endif
#ifndef GL_LEQUAL
#define GL_LEQUAL 0x0203
#endif
#ifndef GL_GREATER
#define GL_GREATER 0x0204
#endif
#ifndef GL_ALWAYS
#define GL_ALWAYS 0x0207
#endif
#ifndef GL_TEXTURE_MAX_LEVEL
#define GL_TEXTURE_MAX_LEVEL 0x813D
#endif
#ifndef GL_MIRRORED_REPEAT
#define GL_MIRRORED_REPEAT 0x8370
#endif
#ifndef GL_REPEAT
#define GL_REPEAT 0x2901
#endif
#ifndef GL_GENERATE_MIPMAP
#define GL_GENERATE_MIPMAP 0x8191
#endif

// Every entry point beyond GL 1.1 that the renderer calls.
//
// The pointers are named `th_`-prefixed rather than taking the name of the function they
// stand for. On Windows the program links against an import library that exports the 1.1
// functions, so a global variable called `glGenBuffers` shadows nothing that matters; on
// Linux the OpenGL client library exports the real 3.3 symbols, and a data object of the
// same name in the executable would either conflict with them or be interposed over them.
// One spelling that works everywhere is worth the six characters.
#define TH_GL_ENTRY_POINTS(X)                                                       \
    X(PFNGLGENBUFFERSPROC, GenBuffers)                                              \
    X(PFNGLDELETEBUFFERSPROC, DeleteBuffers)                                        \
    X(PFNGLBINDBUFFERPROC, BindBuffer)                                              \
    X(PFNGLBUFFERDATAPROC, BufferData)                                              \
    X(PFNGLBUFFERSUBDATAPROC, BufferSubData)                                        \
    X(PFNGLGENVERTEXARRAYSPROC, GenVertexArrays)                                    \
    X(PFNGLDELETEVERTEXARRAYSPROC, DeleteVertexArrays)                              \
    X(PFNGLBINDVERTEXARRAYPROC, BindVertexArray)                                    \
    X(PFNGLENABLEVERTEXATTRIBARRAYPROC, EnableVertexAttribArray)                    \
    X(PFNGLDISABLEVERTEXATTRIBARRAYPROC, DisableVertexAttribArray)                  \
    X(PFNGLVERTEXATTRIBPOINTERPROC, VertexAttribPointer)                            \
    X(PFNGLVERTEXATTRIB4FPROC, VertexAttrib4f)                                      \
    X(PFNGLCREATESHADERPROC, CreateShader)                                          \
    X(PFNGLDELETESHADERPROC, DeleteShader)                                          \
    X(PFNGLSHADERSOURCEPROC, ShaderSource)                                          \
    X(PFNGLCOMPILESHADERPROC, CompileShader)                                        \
    X(PFNGLGETSHADERIVPROC, GetShaderiv)                                            \
    X(PFNGLGETSHADERINFOLOGPROC, GetShaderInfoLog)                                  \
    X(PFNGLCREATEPROGRAMPROC, CreateProgram)                                        \
    X(PFNGLDELETEPROGRAMPROC, DeleteProgram)                                        \
    X(PFNGLATTACHSHADERPROC, AttachShader)                                          \
    X(PFNGLLINKPROGRAMPROC, LinkProgram)                                            \
    X(PFNGLGETPROGRAMIVPROC, GetProgramiv)                                          \
    X(PFNGLGETPROGRAMINFOLOGPROC, GetProgramInfoLog)                                \
    X(PFNGLUSEPROGRAMPROC, UseProgram)                                              \
    X(PFNGLGETUNIFORMLOCATIONPROC, GetUniformLocation)                              \
    X(PFNGLUNIFORM1IPROC, Uniform1i)                                                \
    X(PFNGLUNIFORM1FPROC, Uniform1f)                                                \
    X(PFNGLUNIFORM2FPROC, Uniform2f)                                                \
    X(PFNGLUNIFORM3FPROC, Uniform3f)                                                \
    X(PFNGLUNIFORM4FPROC, Uniform4f)                                                \
    X(PFNGLUNIFORMMATRIX4FVPROC, UniformMatrix4fv)                                  \
    X(PFNGLGENERATEMIPMAPPROC, GenerateMipmap)                                      \
    X(PFNGLBLENDFUNCSEPARATEPROC, BlendFuncSeparate)                                \
    X(PFNGLGENFRAMEBUFFERSPROC, GenFramebuffers)                                    \
    X(PFNGLDELETEFRAMEBUFFERSPROC, DeleteFramebuffers)                              \
    X(PFNGLBINDFRAMEBUFFERPROC, BindFramebuffer)                                    \
    X(PFNGLFRAMEBUFFERTEXTURE2DPROC, FramebufferTexture2D)                          \
    X(PFNGLCHECKFRAMEBUFFERSTATUSPROC, CheckFramebufferStatus)                      \
    X(PFNGLGENRENDERBUFFERSPROC, GenRenderbuffers)                                  \
    X(PFNGLDELETERENDERBUFFERSPROC, DeleteRenderbuffers)                            \
    X(PFNGLBINDRENDERBUFFERPROC, BindRenderbuffer)                                  \
    X(PFNGLRENDERBUFFERSTORAGEPROC, RenderbufferStorage)                            \
    X(PFNGLFRAMEBUFFERRENDERBUFFERPROC, FramebufferRenderbuffer)

#ifdef TH_GL_DECLARE_IMPLEMENTATION
#define TH_GL_FUNCTION(type, name) type th_##name = nullptr;
#else
#define TH_GL_FUNCTION(type, name) extern type th_##name;
#endif

TH_GL_ENTRY_POINTS(TH_GL_FUNCTION)

#undef TH_GL_FUNCTION

// The names GL.cpp's drawing code uses stay `glXyz`; they are macros onto the loaded
// pointers. Defining them here means every call site reads exactly as it did against the
// 1.1 header, while what it resolves to is the pointer.
#define glGenBuffers th_GenBuffers
#define glDeleteBuffers th_DeleteBuffers
#define glBindBuffer th_BindBuffer
#define glBufferData th_BufferData
#define glBufferSubData th_BufferSubData
#define glGenVertexArrays th_GenVertexArrays
#define glDeleteVertexArrays th_DeleteVertexArrays
#define glBindVertexArray th_BindVertexArray
#define glEnableVertexAttribArray th_EnableVertexAttribArray
#define glDisableVertexAttribArray th_DisableVertexAttribArray
#define glVertexAttribPointer th_VertexAttribPointer
#define glVertexAttrib4f th_VertexAttrib4f
#define glCreateShader th_CreateShader
#define glDeleteShader th_DeleteShader
#define glShaderSource th_ShaderSource
#define glCompileShader th_CompileShader
#define glGetShaderiv th_GetShaderiv
#define glGetShaderInfoLog th_GetShaderInfoLog
#define glCreateProgram th_CreateProgram
#define glDeleteProgram th_DeleteProgram
#define glAttachShader th_AttachShader
#define glLinkProgram th_LinkProgram
#define glGetProgramiv th_GetProgramiv
#define glGetProgramInfoLog th_GetProgramInfoLog
#define glUseProgram th_UseProgram
#define glGetUniformLocation th_GetUniformLocation
#define glUniform1i th_Uniform1i
#define glUniform1f th_Uniform1f
#define glUniform2f th_Uniform2f
#define glUniform3f th_Uniform3f
#define glUniform4f th_Uniform4f
#define glUniformMatrix4fv th_UniformMatrix4fv
#define glGenerateMipmap th_GenerateMipmap
#define glBlendFuncSeparate th_BlendFuncSeparate
#define glGenFramebuffers th_GenFramebuffers
#define glDeleteFramebuffers th_DeleteFramebuffers
#define glBindFramebuffer th_BindFramebuffer
#define glFramebufferTexture2D th_FramebufferTexture2D
#define glCheckFramebufferStatus th_CheckFramebufferStatus
#define glGenRenderbuffers th_GenRenderbuffers
#define glDeleteRenderbuffers th_DeleteRenderbuffers
#define glBindRenderbuffer th_BindRenderbuffer
#define glRenderbufferStorage th_RenderbufferStorage
#define glFramebufferRenderbuffer th_FramebufferRenderbuffer
#define glActiveTexture th_ActiveTexture

// Resolves every pointer above through SDL. Returns false if the context lacks one,
// which means the driver did not give a 3.3 core context.
bool ThGlLoadFunctions();

// glActiveTexture is GL 1.3 and has its own pointer, since it is the one entry point the
// renderer calls that the 1.1 header also declares -- calling it through a macro keeps one
// spelling at the call sites.
#ifdef TH_GL_DECLARE_IMPLEMENTATION
PFNGLACTIVETEXTUREPROC th_ActiveTexture = nullptr;
#else
extern PFNGLACTIVETEXTUREPROC th_ActiveTexture;
#endif

inline void ThGlActiveTexture(GLenum unit)
{
    if (th_ActiveTexture)
    {
        th_ActiveTexture(unit);
    }
}

struct CachedState
{
    void Invalidate()
    {
        dirtyMatrix = true;
        dirtyFog = true;
        dirtyViewport = true;
        dirtyColorOp = true;
        dirtyTexArg = true;
        dirtyTexFactor = true;
        dirtyAlphaTest = true;

        currentStride = -1;
        currentVao = 0xFFFFFFFF;
    }
    bool dirtyMatrix = true;
    bool dirtyFog = true;
    bool dirtyViewport = true;
    bool dirtyColorOp = true;
    bool dirtyTexArg = true;
    bool dirtyTexFactor = true;
    bool dirtyAlphaTest = true;

    i32 currentStride = -1;
    GLuint currentVao = 0xFFFFFFFF;
};

class GLGraphics : public ZunGraphics
{
  public:
    static ZunGraphics *Init();

    ~GLGraphics() override
    {
        Exit();
    }

    void Exit() override;

    RendererType GetType() override
    {
        return RENDERER_OPENGL;
    }
    void BeginFrame() override;
    void EndFrame() override;
    void SetFogRange(f32 nearPlane, f32 farPlane) override;
    void SetFogColor(ZunColor color) override;
    void SetColorOp(TextureOpComponent component, ColorOp op) override;
    void SetTextureFactor(ZunColor factor) override;
    void SetTransformMatrix(TransformMatrix type, const ZunMatrix &matrix) override;
    void SetTextureFilter() override;

    void GetViewport(ZunViewport &viewport) override;
    void SetViewport(const ZunViewport &viewport) override;

    void Enable(Capabilities cap) override;
    void Disable(Capabilities cap) override;

    void SetBlendMode(BlendMode srcMode, BlendMode dstMode) override;
    void SetDepthMask(bool enable) override;
    void SetDepthFunc(DepthFunc func) override;

    void SetTextureArg(TextureArg arg) override;

    void SetClearDepth(f32 depth) override;
    void SetClearColor(ZunColor color) override;
    void SetAlphaTestRef(u8 ref) override;
    void Clear(u32 clearBits) override;

    GfxTextureHandle CreateTexture() override;
    void BindTexture(GfxTextureHandle handle) override;
    void DeleteTexture(GfxTextureHandle handle) override;
    void SetTextureImage(u32 width, u32 height, PixelFormat fmt, PixelDataType type,
                         const void *data) override;
    void SetTextureSubImage(i32 xoffset, i32 yoffset, i32 width, i32 height,
                            const void *data) override;

    void ReadPixels(i32 x, i32 y, i32 width, i32 height, void *pixels) override;
    i32 GetRenderWidth() override
    {
        return this->renderWidth;
    }
    i32 GetRenderHeight() override
    {
        return this->renderHeight;
    }
    void DrawPrimitive(PrimitiveType type, i32 startVertex, i32 primitiveCount) override;
    void DrawPrimitiveUP(PrimitiveType type, i32 primitiveCount, const void *vertexData,
                         i32 vertexStride) override;

    void SwapBuffers() override;

  private:
    SDL_GLContext ctx;
    u32 shaderProgram;
    u32 vaos[3][3];
    u32 vbos[3];
    u32 curVbo = 0xFFFFFFFF;
    u32 blitProgram;
    u32 blitVao;
    u8 alphaRef = 0;
    TextureArg texArg = TEX_ARG_DIFFUSE;
    ZunColor textureFactor = {0xFFFFFFFF};
    ColorOp colorOpRgb = COLOR_OP_MODULATE;
    ColorOp colorOpAlpha = COLOR_OP_MODULATE;

    static constexpr size_t VBO_CAPACITY = 1024 * 1024;
    size_t vboOffset = 0;

    GLuint defaultFbo = 0;
    GLuint fbo = 0;
    GLuint fboColor = 0;
    GLuint fboDepth = 0;

    // The size of the off-screen buffer the game draws into. The game's coordinates stay 640x480
    // whatever this is: they are normalised by the viewport and land in whatever the buffer holds,
    // so making the buffer larger refines the picture rather than changing the layout.
    //
    // The configured resolution sets it as a multiple of 640x480. 1 is the original size.
    i32 renderWidth = 640;
    i32 renderHeight = 480;

    GLuint unitQuadVao = 0;
    GLuint unitQuadVbo = 0;

    ZunMatrix transforms[4];
    ZunViewport viewport;
    bool fogEnabled = false;
    f32 fogNear = 0.0f;
    f32 fogFar = 1.0f;
    ZunColor fogColor = {0};
    ZunColor clearColor = {0};
    bool blendEnabled = false;
    bool depthTestEnabled = false;
    bool alphaTestEnabled = false;
    bool depthMaskEnabled = true;

    GLint u_Model, u_View, u_Proj, u_TextureMatrix;
    GLint u_ScreenSpace, u_Viewport;
    // The buffer's size, so the shader can snap screen-space vertices to its pixel grid.
    GLint u_RenderSize;
    GLint u_UseTexture, u_Texture;
    GLint u_ColorOpRgb, u_ColorOpAlpha, u_TexArg, u_TextureFactor;
    GLint u_AlphaTest, u_AlphaRef;
    GLint u_FogEnabled, u_FogColor, u_FogNear, u_FogFar;
    GLint u_BlitTexture = -1;

    CachedState stateCache;

    u64 prevTicks = 0;

    void Flush()
    {
        if (g_AnmManager && g_AnmManager->spritesToDraw != 0)
        {
            g_AnmManager->Flush();
        }
    }

    static GLuint CompileShader(GLenum type, const char *source)
    {
        u32 shader = glCreateShader(type);
        const GLchar *sources[1] = {source};
        glShaderSource(shader, 1, sources, nullptr);
        glCompileShader(shader);

        GLint isCompiled = 0;
        glGetShaderiv(shader, GL_COMPILE_STATUS, &isCompiled);
        if (!isCompiled)
        {
            char log[512];
            glGetShaderInfoLog(shader, 512, nullptr, log);
            Supervisor::DebugPrint("shader compile error: %s\n", log);
            return 0;
        }
        return shader;
    }
};
