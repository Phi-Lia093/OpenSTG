#pragma once

#include "core/ZunColor.hpp"
#include "core/ZunMath.hpp"
#include "core/ZunTimer.hpp"
#include "core/inttypes.hpp"
#include "core/utils.hpp"

extern const u32 g_TextureFormatD3D8Mapping[6];
extern const i32 g_TextureBytesPerPixel[7];

enum AnmVarId
{
    ANM_VAR_INT1_1 = 10000,
    ANM_VAR_INT1_2 = 10001,
    ANM_VAR_INT1_3 = 10002,
    ANM_VAR_INT1_4 = 10003,
    ANM_VAR_FLOAT_1 = 10004,
    ANM_VAR_FLOAT_2 = 10005,
    ANM_VAR_FLOAT_3 = 10006,
    ANM_VAR_FLOAT_4 = 10007,
    ANM_VAR_INT2_1 = 10008,
    ANM_VAR_INT2_2 = 10009,
};

enum AnmEaseMode
{
    ANM_EASE_IN_QUAD = 1,
    ANM_EASE_IN_CUBIC = 2,
    ANM_EASE_IN_QUART = 3,
    ANM_EASE_OUT_QUAD = 4,
    ANM_EASE_OUT_CUBIC = 5,
    ANM_EASE_OUT_QUART = 6,
};

struct AnmLoadedSprite
{
    i32 sourceFileIndex;
    Float2 startPixelInclusive;
    Float2 endPixelInclusive;
    f32 textureHeight;
    f32 textureWidth;
    Float2 uvStart;
    Float2 uvEnd;
    f32 heightPx;
    f32 widthPx;
    f32 cols;
    f32 rows;
    i32 spriteId;
};

struct AnmRawInstr
{
    i16 opcode;
    u16 size;
    i16 time;
    u16 flags;
    AnyArg args[];
};
static_assert(sizeof(AnmRawInstr) == 0x8);

struct AnmVmBase
{
    ZunVec3 rotation;
    ZunVec3 prevRotation;
    ZunVec3 angleVel;
    Float2 scale;
    Float2 prevScale;
    Float2 scaleGrowth;
    Float2 uvScrollPos;
    Float2 prevUvScrollPos;
    ZunTimer currentTimeInScript;
    ZunTimer waitTimer;
    ZunTimer interpStartTimes[5]; /* pos = 0, color, alpha, rotate, scale
                                            in that order */
    ZunTimer interpEndTimes[5];
};

struct AnmVm : AnmVmBase
{
    AnmVm()
    {
        memset(this, 0, sizeof(AnmVm));
        this->activeSpriteIdx = -1;
    }

    void SetInvisible()
    {
        this->visible = 0;
    }

    void SetInterrupt(i16 interrupt)
    {
        this->pendingInterrupt = interrupt;
    }

    void SetRotationZ(f32 z)
    {
        this->rotation.z = z;
    }

    static void AssignVm(AnmVm *out, AnmVm *vm)
    {
        if (out->anmFileIdx != vm->anmFileIdx || vm->currentInstruction)
        {
            *out = *vm;
            return;
        }

        // The slot already held this animation, so the whole state is not copied. The fields that
        // decide how big the sprite is are, and they have to be: a scale that was left behind grows
        // on every reuse, and a bullet that inherited one looked as though it grew without end.
        out->scale = vm->scale;
        out->prevScale = vm->prevScale;
        out->scaleGrowth = vm->scaleGrowth;
        out->color = vm->color;
        out->visible = vm->visible;
        out->active = vm->active;
        out->currentInstruction = vm->currentInstruction;
        out->currentTimeInScript = vm->currentTimeInScript;
    }

    void UpdatePrev()
    {
        this->prevRotation = this->rotation;
        this->prevScale = this->scale;
        this->prevUvScrollPos = this->uvScrollPos;
        this->prevColor = this->color;
        this->prevColor2 = this->color2;
        this->prevUseColor2 = this->useColor2;
        this->prevPos = this->pos;
    }

    i32 *GetVar(i32 *paramId, u16 mask, u32 idx);
    f32 *GetFloatVar(f32 *paramId, u16 mask, u32 idx);
    f32 GetFloatVarValue(f32 arg);
    i32 GetVarValue(i32 arg);
    void Initialize();

    u8 easeModes[5];
    // pad 3
    i32 intVars1[4];
    f32 floatVars[4];
    i32 intVars2[2];
    Float2 uvScrollVel;
    ZunMatrix baseTransformMatrix;
    ZunMatrix matrix;
    ZunMatrix worldTransformMatrix;
    ZunMatrix uvMatrix;
    ZunColor color;
    ZunColor color2;
    ZunColor prevColor;
    ZunColor prevColor2;
    union {
        u32 flags;
        struct
        {
            u32 visible : 1;
            u32 active : 1;
            u32 updateRotation : 1;
            u32 updateScale : 1;
            u32 blendMode : 1;
            u32 flag6 : 1;
            u32 flag7 : 1;
            u32 useOffset : 1;
            u32 flip : 2;
            u32 anchor : 2;
            u32 zWriteDisable : 1;
            u32 isStopped : 1;
            u32 cameraMode : 1;
            u32 skipTransform : 1;
            u32 useColor2 : 1;
            u32 prevUseColor2 : 1;
        };
    };
    i16 autoRotate;
    i16 pendingInterrupt;
    ZunVec3 pos;
    ZunVec3 prevPos;
    i16 activeSpriteIdx;
    i16 baseSpriteIdx;
    i16 anmFileIdx;
    // pad 2
    AnmRawInstr *beginningOfScript;
    AnmRawInstr *currentInstruction;
    AnmLoadedSprite *sprite;
    ZunVec3 posInterpInitial;
    ZunVec3 posInterpFinal;
    ZunVec3 rotateInterpInitial;
    ZunVec3 rotateInterpFinal;
    Float2 scaleInterpInitial;
    Float2 scaleInterpFinal;
    ZunColor colorInterpInitialColor;
    ZunColor colorInterpFinalColor;
    ZunVec3 offset;
    i32 timeOfLastSpriteSet;
    u8 fontWidth;
    u8 fontHeight;
    u8 unused_242[10];
};
