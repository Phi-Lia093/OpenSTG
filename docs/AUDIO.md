# Audio

Everything the game plays, and where it comes from.

## One door

The rest of the game asks for sound in one place:

```cpp
g_AudioService.PlaySfx(SOUND_SHOT);      // an effect, by number
g_AudioService.PreloadBgm(slot, name);   // a slot holds a track name
g_AudioService.PlayLoadedBgm(slot);      // play whatever the slot holds
g_AudioService.FadeOutBgm(seconds);
g_AudioService.Update();                 // once per frame, keeps the music fed
```

Nothing above that line knows whether the music is streamed PCM or a soundfont playing a MIDI file, and
nothing knows what a backend is.

```
AudioService
  ├─ SoundMixer      effects: one packed buffer, 32 voices, a lock-free queue
  ├─ BgmStream       music: thbgm.dat streamed through a ring buffer
  ├─ MidiSynth       music: MIDI played through an embedded soundfont
  └─ WasapiBackend   the device
```

## The device

`WasapiBackend` tries exclusive mode first: the device takes the mixer's own format, with the smallest
period the driver offers, and nothing in the system resamples the output. Exclusive fails when another
program holds the device, so shared mode is the fallback, at the device's mix format, with the backend
resampling. A machine with no device gets silence and a line in the log; it does not fail to start.

The mixer works at 44100 Hz, stereo, 32-bit float. That is fixed, because both music sources and every
effect are brought to it.

## Effects

Thirty effects arrive in five shapes -- mono or stereo, eight or sixteen bits, at 22.05 or 44.1 kHz.
`tools/pack_sfx.py` brings them all to one shape at build time and lays them end to end in
`assets/audio/se.pcm`, with `se.toml` naming each one's offset and mapping the game's sound numbers onto
them at the volume and priority the original table gave.

Playing one is a pointer and a counter: the game thread pushes a number into a lock-free queue and
returns; the audio thread starts a voice at that offset. No decoding, no file, no allocation — which is
what makes the latency one buffer.

The game's numbers are not contiguous and several name the same sample at different volumes; that is the
original's table, not an accident. They live in `src/audio/SoundIdx.hpp`.

## Music, in two forms

The original offered its music as streamed PCM or as MIDI, chosen in the options menu; so does this.

**Streamed.** `thbgm.dat` is four hundred megabytes, so a track is an offset and a length and a ring
buffer holds the next second. The game thread keeps the ring full; the audio thread only copies out of
it, because reading a file on the audio thread is how a game drops a frame. Each track's index entry also
records where the loop returns to, so a track plays its introduction once and its body forever.

`assets/audio/bgm.toml` replaces the original binary format table; `tools/convert_bgm_fmt.py` generates
it.

**Synthesised.** The MIDI files are in `assets/audio/midi/` — the only original data the project carries,
by decision, because they are the music in its composed form and the game reads them as assets.
`MidiFile` parses a standard MIDI file into timed events once, when a slot is filled. Playback walks
those events as the sample clock passes their ticks, computing the tick from the tempo map rather than
accumulating it, so a tempo change cannot drift the mapping over a long track. These files have no loop
markers, so they loop as a whole.

The synthesiser is TinySoundFont, playing a Roland SC-88 soundfont that is **data in the executable**.
It is not a Windows resource: a resource script is a Windows feature, and the same bytes would have to be
embedded three ways for three platforms. `tools/embed_binary.py` writes a COFF object with the bytes in
`.rdata` and two symbols naming its extent, which every linker understands, and the build regenerates it
only when the soundfont changes. Only the icon still goes through the resource script.

## Fading

Both forms fade, and `FadeOutBgm` fades whichever is playing. The caller does not choose.

## Volumes

Two numbers, applied where they belong: `sfxGain` to the effects, `musicGain` to the synthesised music,
and the stream's own gain to the streamed music. They were one number once, which meant turning the
effects down also turned MIDI music down while the streamed music was unaffected.

## What is not here

The miniaudio library and the winmm MIDI player are gone, along with the command queue that fed them.
The old player held a `ma_sound` per effect slot, a format table for the archive, and a state machine
that spread loading a track across several frames; none of that is needed when a track is an offset.
