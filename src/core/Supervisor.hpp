#pragma once

#include "audio/MidiOutput.hpp"
#include "core/ZunBool.hpp"
#include "core/ZunMath.hpp"
#include "render/ZunGraphics.hpp"
#include "core/inttypes.hpp"
#include <SDL3/SDL_gamepad.h>
#include <chrono>

extern u16 g_CurFrameRawInput;
extern u16 g_CurFrameGameInput;
extern u16 g_LastFrameRawInput;
extern u16 g_LastFrameGameInput;
extern u16 g_IsEighthFrameOfHeldInput;
extern u16 g_NumOfFramesInputsWereHeld;

enum MusicMode
{
    MUSIC_OFF,
    MUSIC_WAV,
    MUSIC_MIDI,
};

enum Difficulty
{
    DIFF_EASY,
    DIFF_NORMAL,
    DIFF_HARD,
    DIFF_LUNATIC,
    DIFF_EXTRA,
    DIFF_PHANTASM,
    DIFF_COUNT,
};

enum EffectQuality
{
    QUALITY_WORST,
    QUALITY_MEDIUM,
    QUALITY_BEAUTIFUL,
};

enum SupervisorState
{
    SUPERVISOR_STATE_EXIT = -1,
    SUPERVISOR_STATE_INIT,
    SUPERVISOR_STATE_MAINMENU,
    SUPERVISOR_STATE_GAMEMANAGER,
    SUPERVISOR_STATE_NEXT_STAGE,
    SUPERVISOR_STATE_EXIT_ERROR,
    SUPERVISOR_STATE_RESULTSCREEN,
    SUPERVISOR_STATE_RESULTSCREEN_FROM_GAME,
    SUPERVISOR_STATE_REPLAY_END,
    SUPERVISOR_STATE_MUSICROOM,
    SUPERVISOR_STATE_ENDING,
    SUPERVISOR_STATE_RESTART_FROM_BEGINNING,
    SUPERVISOR_STATE_RESTART_STAGE,
    SUPERVISOR_STATE_NEXT_STAGE_USELESS,
};


// The key bound to each action, as an SDL scancode. -1 is unbound.
//
// One key per action, unlike the game's built-in table which lets several keys reach the same
// action -- both shifts for focus, both controls for skip, the arrow keys and the numeric keypad
// for the directions. A binding the player sets should be the one they pressed, and a second key
// arriving at the same action afterwards is confusing when the menu shows only one of them.
//
// The directions are here as well. They are not merely a convenience for players without a
// gamepad: the menu is driven by the same actions, and a binding that moved the player but not the
// cursor would be worse than not offering it.
struct KeyMapping
{
    i16 shoot;
    i16 bomb;
    i16 focus;
    i16 menu;
    i16 up;
    i16 down;
    i16 left;
    i16 right;
    i16 skip;
    // Keys that are not controls but commands: leaving a run, restarting one, and taking a
    // screenshot. They were fixed keys before; making them bindable is what lets every key the
    // game reads be chosen rather than assumed.
    //
    // There is no binding for quitting. The game is closed from the menu, which is where it was
    // always closed from -- the Home key was never a quit key, and treating it as one took away
    // the snapshot it actually made.
    i16 returnToTitle;
    i16 reset;
    i16 screenshot;
};

// The defaults, used when the configuration has no key section and when the key config menu's
// reset row is chosen.
extern const KeyMapping g_DefaultKeyMapping;

// The keys currently bound, in the configuration file's [keys] section.
//
// Kept beside GameConfiguration rather than inside it: that struct's layout is pinned to the
// original binary's by a static assert, and it describes the original game's settings. This one
// is new, and giving it a place of its own says so.
extern KeyMapping g_KeyMapping;

struct GameConfiguration
{
    // The gamepad button mapping the original stored here. The game no longer reads a gamepad, but
    // the layout of this struct matches the original's and is checked against it, so the space it
    // used is kept as padding rather than removed.
    u8 pad[2 + 0x12];
    i32 version;
    i16 padAxisX;
    i16 padAxisY;
    u8 lifeCount;
    u8 bombCount;
    u8 colorMode16bit;
    u8 musicMode;
    u8 playSounds;
    u8 defaultDifficulty;
    u8 windowed;
    // An index into the resolution table in ConfigFile.cpp. 1 is 1280x960, which is what a window
    // opens at when the setting is absent.
    u8 resolution;
    u8 frameskipConfig;
    u8 effectQuality;
    u8 slowMode;
    u8 shotSlow;
    u8 unused_27[12];
    union {
        u32 opts;
        struct
        {
            u32 colorAddEmulation : 1;
            u32 noVertexBuffers : 1;
            u32 use16BitTextures : 1;
            u32 forceBackBufferClear : 1;
            u32 disableItemDrawAroundPlayfield : 1;
            u32 disableGouraud : 1;
            u32 disableZBuffer : 1;
            u32 unused : 1;
            u32 disableTextureBlend : 1;
            u32 forceReferenceRender : 1;
            u32 disableFog : 1;
            // The original turned this on to stop using DirectInput for pad and keyboard. Neither
            // exists here, but the bit is part of the stored layout and the setting is still
            // written, so it is kept rather than renumbered.
            u32 disableDinput : 1;
            u32 redrawEveryFrame : 1;
            u32 preloadBgm : 1;
            u32 disableVsync : 1;
        };
    };
};
static_assert(sizeof(GameConfiguration) == 0x38);

struct Supervisor
{
    static void DebugPrint(const char *fmt, ...);

    static ZunResult RegisterChain();

    static ZunResult AddedCallback(Supervisor *arg);
    static ZunResult DeletedCallback(Supervisor *arg);
    static u32 OnUpdate(Supervisor *arg);
    static u32 OnDraw(Supervisor *arg);

    void CheckTiming();
    static i32 CheckVSync();
    static void DrawFpsCounter(i32 param_1);
    i32 FadeOutMusic(f32 musicFadeFrames);
    static void StopMidiTimer(MidiTimer *timer);
    i32 DisableFog();
    i32 EnableFog();
    i32 LoadAudio(i32 idx, const char *path);
    ZunResult LoadConfig(const char *configFilename);
    static ZunResult LoadGameData();
    ZunResult PlayAudio(const char *path);
    ZunResult PlayLoadedAudio(i32 idx);
    i32 TakeSnapshot(const char *filename);
    ZunResult StopAudio();
    void TickTimer(i32 *frames, f32 *subFrames);
    void UpdateStartupTime();
    void UpdateTime();

    i32 IsSlowMode();

    ZunBool IsSoftwareTexturing()
    {
        return this->cfg.disableTextureBlend | this->cfg.colorAddEmulation;
    }

    ZunBool IsClearingBackbuffer()
    {
        return this->cfg.forceBackBufferClear | this->cfg.disableItemDrawAroundPlayfield;
    }

    ZunBool VsyncDisabled()
    {
        return this->vsyncDisabled;
    }

    ZunGraphics *gfxDevice;
    ZunMatrix viewMatrix;
    ZunMatrix projectionMatrix;
    ZunMatrix viewProjectionMatrix;
    ZunViewport viewport;
    DummyMidiTimer *midiTimer;
    GameConfiguration cfg;
    i32 calcCount;
    i32 wantedState;
    i32 curState;
    i32 prevState;
    i32 unused_160;
    i32 renderSkipFrames;
    ZunBool isInEnding;
    ZunBool vsyncDisabled;
    ZunBool lockableBackBuffer;
    u32 lastFrameTime;
    f32 effectiveFramerateMultiplier;
    MidiOutput *midiOutput;
    f32 framerateMultiplier;
    f32 fpsAccumulator;
    i16 curFps;
    i16 unused_18a;
    union {
        u32 flags;
        struct
        {
            u32 usingTnLHal : 1;
            u32 hasLockableBackbuffer : 1;
            u32 supports32BitTex : 1;
            u32 timingBad : 1;
            u32 deviceNotReset : 1;
            u32 forceIntegerTimer : 1;
        };
    };
    u64 lastTotalPlayTimeUpdate;
    u64 currentTime;
    u64 perfFrequency;
    u64 prevPerfCounter;
    u64 curPerfCounter;
    std::chrono::time_point<std::chrono::system_clock> prevTime;
    std::chrono::time_point<std::chrono::system_clock> curTime;
    i32 timingErrorCount;
    i32 isFpsBad;
    i32 maxTimingError;
    i32 timingSpikeAccumulator;
    i32 timingBadCount;
    ZunBool checkTiming;
    ZunBool fogEnabled;
    i32 exeChecksum;
    i32 exeSize;
    i32 versionDataSize;
    char *versionData;
};

extern Supervisor g_Supervisor;

#define NUKE_SUPERVISOR() memset(&g_Supervisor, -1, sizeof(g_Supervisor))

inline ZunBool IsInitialStageLoad()
{
    return g_Supervisor.curState != SUPERVISOR_STATE_NEXT_STAGE &&
           g_Supervisor.curState != SUPERVISOR_STATE_RESTART_STAGE &&
           g_Supervisor.curState != SUPERVISOR_STATE_NEXT_STAGE_USELESS;
}
