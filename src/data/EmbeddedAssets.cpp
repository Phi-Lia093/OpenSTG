#include "data/EmbeddedAssets.hpp"

#include <SDL3/SDL_iostream.h>

#include "data/FileSystem.hpp"

// The font object, written by tools/embed_binary.py. Both symbols are extern "C": the
// script emits plain C names, and on a 32-bit target the linker supplies the leading
// underscore itself, so these read exactly as the script wrote them.
extern "C" const unsigned char th07_font[];
extern "C" const unsigned char th07_font_end[];

namespace EmbeddedAssets
{
namespace
{
// Whether the object actually carries the font. An object built from an empty file still
// defines both symbols, so the extent is checked rather than assumed.
u32 Extent()
{
    const auto *begin = reinterpret_cast<const unsigned char *>(th07_font);
    const auto *end = reinterpret_cast<const unsigned char *>(th07_font_end);
    return end > begin ? (u32)(end - begin) : 0;
}
} // namespace

const void *FontData()
{
    const u32 size = Extent();
    return size ? (const void *)th07_font : nullptr;
}

u32 FontSize()
{
    return Extent();
}

SDL_IOStream *OpenFontStream()
{
    const u32 size = FontSize();
    if (size > 0)
    {
        // The bytes are in the image, which lives for the whole process, so the stream can
        // read them in place rather than copying 8.8 MB.
        return SDL_IOFromConstMem(FontData(), (size_t)size);
    }
    return SDL_IOFromFile(FileSystem::GetBasePath("msgothic.ttc").c_str(), "rb");
}

} // namespace EmbeddedAssets
