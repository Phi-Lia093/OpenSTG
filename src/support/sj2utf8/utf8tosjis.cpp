#include "support/sj2utf8/utf8tosjis.hpp"

#include "core/inttypes.hpp"
#include "support/sj2utf8/sj2utf8.h"

#include <cstdint>
#include <unordered_map>

namespace
{
u32 DecodeUtf8(const std::string &text, size_t &index)
{
    const u8 first = (u8)text[index++];
    if (first < 0x80)
    {
        return first;
    }
    if ((first & 0xe0) == 0xc0 && index < text.size())
    {
        return ((u32)(first & 0x1f) << 6) | ((u8)text[index++] & 0x3f);
    }
    if ((first & 0xf0) == 0xe0 && index + 1 < text.size())
    {
        const u32 value = ((u32)(first & 0x0f) << 12) |
                          (((u8)text[index] & 0x3f) << 6) |
                          ((u8)text[index + 1] & 0x3f);
        index += 2;
        return value;
    }
    if ((first & 0xf8) == 0xf0 && index + 2 < text.size())
    {
        const u32 value = ((u32)(first & 0x07) << 18) |
                          (((u8)text[index] & 0x3f) << 12) |
                          (((u8)text[index + 1] & 0x3f) << 6) |
                          ((u8)text[index + 2] & 0x3f);
        index += 3;
        return value;
    }
    return '?';
}

const std::unordered_map<u32, std::pair<u8, u8>> &ReverseTable()
{
    static const std::unordered_map<u32, std::pair<u8, u8>> table = [] {
        std::unordered_map<u32, std::pair<u8, u8>> result;
        for (u32 lead = 0x81; lead <= 0xfc; lead++)
        {
            if (lead > 0x9f && lead < 0xe0)
            {
                continue;
            }
            for (u32 trail = 0x40; trail <= 0xfc; trail++)
            {
                if (trail == 0x7f)
                {
                    continue;
                }
                char pair[3] = {(char)lead, (char)trail, 0};
                const std::string utf8 = sj2utf8(std::string(pair, 2));
                if (utf8.empty())
                {
                    continue;
                }
                size_t index = 0;
                const u32 code = DecodeUtf8(utf8, index);
                if (code == 0x20)
                {
                    continue;
                }
                result.emplace(code, std::make_pair((u8)lead, (u8)trail));
            }
        }
        for (u32 code = 0xff61; code <= 0xff9f; code++)
        {
            result.insert_or_assign(code, std::make_pair((u8)(0xa1 + code - 0xff61), (u8)0));
        }
        // Windows CP932 and the strict JIS table disagree on a few compatibility
        // characters; the game text uses the CP932 forms.
        result.insert_or_assign(0xff5e, std::make_pair((u8)0x81, (u8)0x60));
        result.insert_or_assign(0x301c, std::make_pair((u8)0x81, (u8)0x60));
        return result;
    }();
    return table;
}
} // namespace

std::string utf8ToSjis(const std::string &input)
{
    std::string output;
    output.reserve(input.size());
    const auto &table = ReverseTable();
    size_t index = 0;
    while (index < input.size())
    {
        const u32 code = DecodeUtf8(input, index);
        if (code < 0x80)
        {
            output.push_back((char)code);
            continue;
        }
        auto found = table.find(code);
        if (found == table.end())
        {
            output.push_back('?');
            continue;
        }
        output.push_back((char)found->second.first);
        if (found->second.second != 0)
        {
            output.push_back((char)found->second.second);
        }
    }
    return output;
}
