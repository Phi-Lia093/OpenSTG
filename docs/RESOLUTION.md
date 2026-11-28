# Resolution

The game's own coordinates are 640x480 and stay that way. What changes is how large a picture
those coordinates are drawn into, and how large the window is made to show it.

## The setting

```toml
[game]
windowed   = true
resolution = "1280x960"
```

Each entry in `ConfigFile.cpp`'s resolution table is a whole multiple of 640x480:

| Size | Multiple |
| --- | --- |
| `640x480` | 1x |
| `1280x960` | 2x |
| `1920x1440` | 3x |
| `2560x1920` | 4x |
| `3840x2880` | 6x |

Whole multiples keep the picture pixel-exact: at 1.5x every game pixel would fall between screen
pixels and be interpolated, and the text shows it first. `TH07_RENDER_SCALE=n` overrides the
setting, which is what makes a size testable without editing the configuration between runs.

Fullscreen ignores the setting and uses the display's own resolution, with the 4:3 picture
centred and bars at the sides.

## How it works

The game draws into an off-screen buffer, and that buffer is copied to the window at the end of
each frame, scaled and centred. Nothing in the game knows the buffer's size:

    game coordinates (640x480)
        -> normalised by the viewport
        -> whatever the buffer holds
        -> copied to the window, centred with bars

So a larger buffer refines the picture rather than changing the layout, and every coordinate in
the game, every collision check and every menu position is untouched.

Three places had to change:

| Where | What |
| --- | --- |
| `GameWindow.cpp` | the window is created `GameRenderScale()` times 640x480 |
| `GL.cpp` renderer setup | the buffer is the same size, so the two match pixel for pixel |
| `GL.cpp` `SetViewport` | `glViewport` names the part of the buffer the normalised coordinates land in, and is scaled to match |

## What went wrong, and why it is worth writing down

Three faults, each visible only after the one before it was fixed.

**The picture sat in the corner.** `glViewport` was given the game's 640x480 rather than the
buffer's size, so the whole picture was drawn at its original size into the bottom-left quarter of
a larger buffer.

**A seam between every pair of tiles.** The HUD's fabric background is a 32-pixel square repeated
across the screen. Two adjacent tiles share an edge coordinate, and turning that coordinate into
a normalised one and back does not return it: 16/640 has no exact binary form, so the two sides of
each seam landed a fraction of a pixel apart. At 640x480 the fraction is smaller than a pixel and
the rasteriser rounds it away; at twice the size it is not, and a line opened between every tile.
The vertex shader now rounds to the render pixel grid before normalising, so both sides of a seam
compute the same integer.

**The seams were pale, not dark.** A sprite whose lower edge is the texture's last row has an end
coordinate of exactly 1.0, and the textures repeat -- at 1.0 the sampler wraps to row 0, which in
these sheets is white, and linear filtering blends it into the sprite's last row. The UV rectangle
is now pulled in by half a texel on each side, which keeps the sampling inside the sprite at any
magnification.

The first two would have been found much faster from a screenshot of the fault and its coordinates
than from reading the drawing code.

## Still to do

The artwork is still 2003's. Scaling a texture up keeps its edges as sharp as the buffer allows
but cannot add detail that was never there, so the gain is in text, sprite outlines and the
precision of interpolated motion rather than in the sprites themselves. Redrawing the art at a
larger size is a separate job; when it happens, nothing here needs to change.
