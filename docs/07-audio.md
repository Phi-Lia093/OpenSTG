# 07 · 音频

## 1. 结构

游戏只通过一个门面 `AudioService` 发声；它后面是混音器、两个音乐源和一个设备后端：

```
AudioService（src/audio/AudioService.cpp）
  ├─ SoundMixer   （Mixer.cpp）   音效：一个打包缓冲、32 个 voice、无锁触发队列
  ├─ BgmStream    （BgmStream.cpp）流式音乐：thbgm.dat + bgm.toml，环形缓冲
  ├─ MidiSynth    （MidiSynth.cpp）MIDI 音乐：SMF 解析 + TinySoundFont + 嵌入 SF2
  └─ SDLAudioBackend（backend/SDLBackend.cpp）SDL3 音频设备
```

固定混音格式：**44100 Hz、2 声道、32-bit float**（所有源都先转到它）。游戏只调：

```cpp
g_AudioService.PlaySfx(SOUND_SHOT);      // 按音效号
g_AudioService.PreloadBgm(slot, name);   // 槽位装一个曲名
g_AudioService.PlayLoadedBgm(slot);
g_AudioService.PlayBgmByName(path);
g_AudioService.StopBgm() / FadeOutBgm(seconds);
g_AudioService.Update();                 // 每 calc 帧补 BGM 环形缓冲
```

上层（`Supervisor`）把游戏里的"音频槽/曲名"翻译成这些调用，再按 `cfg.musicMode` 决定用流式还是 MIDI。

## 2. 设备后端（SDL3）

- `SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, {F32,2,44100}, callback, this)`；
- 读回设备实际格式，`DeviceRate()` 用目标采样率；
- SDL 线程回调里按 ≤2048 帧分块渲染，再把结果 `SDL_PutAudioStreamData` 喂回 SDL 流（拉/推混合）；
- 没有音频设备时 `InitDevice` **返回成功**、游戏静音继续（"不该因为没声卡就不让玩"）。`Shutdown` 从未被调用。

设备打不开、SE 包缺失、BGM 索引缺失、SF2 缺失，每一层都只记日志并降级：可用的部分继续工作。

## 3. 音效（SE）

- 构建期 `tools/pack_sfx.py` 把 30 个原始 WAV 统一成 44.1 kHz/16-bit/立体声，首尾相接写进 `assets/audio/se.pcm`（裸 PCM，无 WAV 头，6,410,640 B ≈ 36.34 s），并生成 `se.toml`：
  - 30 个 `[[region]]`：`name`/`offset`（帧）/`frames`；
  - 38 个 `[[sound]]`：`index`（游戏音效号）/`region`/`volume`（百分之一 dB）/`priority`。
- 运行时 `SoundMixer::Load` 用**手写行扫描器**解析 TOML（不是 `data/Toml.cpp`），把 region 变成 `se.pcm` 内的指针；`SoundIdx.hpp` 定义游戏音效号（0..37，有空洞，多个号共享同一 region 但音量不同）。
- `Trigger(idx)` 在游戏线程把音效号压进 64 项无锁队列（满了丢弃，不阻塞）；音频线程每块开头取空队列，分配 32 个 voice（先找空闲，否则抢"播放进度最大"的），把 i16 转 float、乘增益、叠加。
- `se.toml` 里的 `priority` 目前**没有用于 voice 抢占**；`[sample]`/`[pack]` 元数据被忽略（格式写死 44.1k/2ch/16bit）。

## 4. 流式音乐（WAV 模式）

- `thbgm.dat`：16 字节头（`"ZWAV"` + version 1 + `0x700`，由 `Supervisor::LoadConfig` 校验），之后是连续的 16-bit/44.1kHz/立体声 PCM 轨，无逐轨头。
- `assets/audio/bgm.toml`（由 `convert_bgm_fmt.py` 从原版 `thbgm.fmt` 生成）给出 20 条轨的 `id`、`offset`（字节）、`bytes`（总长）、`intro_bytes`（前奏长度 = 循环点）。`BgmStream::Find` 会把 `"bgm/th07_01"` 之类归一化成 `th07_01` 匹配。
- 流式模型：**2 秒环形缓冲**。游戏线程每帧 `Update()` 把文件读进环（单次最多 64 KiB）；音频线程只从环里拷，播放位置越过 `intro_bytes` 对应点后，到轨尾 seek 回 `offset+intro_bytes`。即"前奏一次、主体循环"。
- 淡出：`FadeOut(seconds)` 在音频线程按帧线性衰减。

## 5. MIDI 音乐

- `assets/audio/midi/th07_*.mid`（20 个）是项目**有意携带**的原版 MIDI（"音乐以创作形态存在"）。
- `MidiFile::Load` 是一个小型 SMF 解析器：读 `MThd`/`MTrk`、支持 running status、只保留 Set-Tempo 元事件、忽略其它元事件/SysEx、记录 `endTick`。限制：不支持 SMPTE 分帧、忽略 format 2、不校验 chunk 长度。
- `MidiSynth::Load` 从内存加载嵌入的 `MicrosoftGSWavetableSynth.sf2`（3.29 MB），`TSF_STEREO_INTERLEAVED`、44100 Hz。`tsf.h` 是 TinySoundFont 0.9（MIT，单头文件软件合成器）。
- 播放：按采样时钟走 tempo map 把样本时间映射到 tick，逐事件执行（note on/off、CC、program change、pitch bend），`tsf_render_short` 渲染后乘增益/淡出混入。
- 循环：**整曲循环**（这些 MIDI 没有 loop 标记）；循环点计算用硬编码 120 BPM，忽略 tempo map，所以非 120 BPM 的曲子循环会早/晚。

## 6. 音乐模式与槽位

- `MusicMode`：`MUSIC_OFF` / `MUSIC_WAV` / `MUSIC_MIDI`，对应配置 `[game] music_mode = "off"|"wav"|"midi"`。
- 默认值 **auto**：`Supervisor::LoadConfig` 检查 `thbgm.dat` 是否存在且头合法，是则 WAV，否则 MIDI。
- 游戏用"槽位"（slot）管理音乐：`PreloadBgm(slot, name)` 装名，`PlayLoadedBgm(slot)` 播。WAV 模式把 `.mid` 扩展名改写成 `.wav` 只作标识（没有散落 wav 文件）；MIDI 模式加载 `audio/midi/<name>.mid` 合成，缺文件则回退到同 id 的流式轨，再缺就静音。
- 选项菜单可以循环切换 off→wav→midi 并持久化。第六面有特殊编排：进入时停掉常规 BGM 并把 `bgm/th07_13b.mid` 预载到**槽位 2**；第 300 帧 Gui 播放槽位 0（普通关卡曲），槽位 2 由幽幽子的 ECL ex 指令 `ExInsYuyukoPlayResurrectionButterflyBgm` 在战斗阶段播放。

## 7. 已知问题

| 问题 | 说明 |
| --- | --- |
| **双重重采样** | Mixer 把 44.1k 重采样到 `DeviceRate()` 后交给 SDL，而 SDL 流输入仍是 44.1k，SDL 又转一次到设备率。48 kHz 设备上会双重转换，音高/速度约偏 8.8%（除非设备直接接受 44.1k）。修法：二者只留一个 |
| 音频线程分配内存 | `Mixer::Render` 每块 `scratch.assign`，`MidiSynth::Mix` 每块构造 `std::vector`，违反"音频线程不分配"的约定 |
| 控制状态跨线程非原子 | `BgmStream` 的 `playing/paused/gain/fadeRemaining`、Midi 的播放状态由游戏线程和音频线程同时读写，没有同步 |
| BGM 循环点可能越界 | 每次 refill 先读最多 64 KiB 再判断是否越过 `trackEnd`，越过部分（下一轨开头）会先被消费，循环接缝可能多出最多 ~0.37 s |
| MIDI 循环点用 120 BPM | 非 120 BPM 曲目循环偏早/偏晚 |
| 鼓通道不是打击乐 | 只有收到 program change 时 channel 9 才按鼓处理；没有 program change 的鼓会被当旋律 |
| 设置项无效 | `game.play_sounds` 会被解析/持久化/在选项里显示，但 `PlaySfx` 不检查它；`audio.preload_bgm` 是空实现；`SetVolumes` 无调用者（增益恒为 1.0） |
| off 模式不停 MIDI | 选项切换是先 `StopAudio()` 再改模式，而 MIDI 的 `StopAudio` 直接返回错误，已播放的合成音乐不会停；`FadeOutMusic` 的 MIDI 分支为空 |
| `Shutdown` 未调用 | 设备直到进程退出才关闭；没有显式清理 |
| `se.toml` priority 未用 | voice 抢占只看进度，不看优先级 |
| SFX 音量设置 | 只有跨通道增益（`sfxGain`/`musicGain`），且从未被设置 |

## 8. 运行时音频资产

| 文件 | 必需？ | 缺失时 |
| --- | --- | --- |
| `assets/audio/se.pcm` + `se.toml` | 否 | 无音效 |
| `assets/audio/bgm.toml` | WAV 模式需要 | 流式音乐不可用 |
| `thbgm.dat`（exe 旁） | 否 | 自动降为 MIDI 模式；存在但头坏则启动失败 |
| `assets/audio/midi/*.mid` | 否 | 缺曲目回退到流式/静音 |
| 嵌入的 SF2 | 构建时嵌入 | 无法合成 MIDI |
