#include "data/Json.hpp"

#include <cmath>
#include <cstdlib>
#include <cstring>

namespace Json
{
namespace
{
struct Parser
{
    const char *cursor;
    const char *end;
    std::string error;

    void SkipWhitespace()
    {
        while (cursor < end)
        {
            const char c = *cursor;
            if (c == ' ' || c == '\t' || c == '\r' || c == '\n')
            {
                cursor++;
            }
            else
            {
                break;
            }
        }
    }

    bool Fail(const char *message)
    {
        if (error.empty())
        {
            error = message;
        }
        return false;
    }

    bool ParseValue(Value &value)
    {
        SkipWhitespace();
        if (cursor >= end)
        {
            return Fail("unexpected end of input");
        }
        const char c = *cursor;
        if (c == '{')
        {
            return ParseObject(value);
        }
        if (c == '[')
        {
            return ParseArray(value);
        }
        if (c == '"')
        {
            value.type = Type::String;
            return ParseString(value.text);
        }
        if (c == 't' && end - cursor >= 4 && memcmp(cursor, "true", 4) == 0)
        {
            cursor += 4;
            value.type = Type::Boolean;
            value.boolean = true;
            return true;
        }
        if (c == 'f' && end - cursor >= 5 && memcmp(cursor, "false", 5) == 0)
        {
            cursor += 5;
            value.type = Type::Boolean;
            value.boolean = false;
            return true;
        }
        if (c == 'n' && end - cursor >= 4 && memcmp(cursor, "null", 4) == 0)
        {
            cursor += 4;
            value.type = Type::Null;
            return true;
        }
        if (c == '-' || (c >= '0' && c <= '9'))
        {
            return ParseNumber(value);
        }
        return Fail("unexpected character");
    }

    bool ParseObject(Value &value)
    {
        value = Value{};
        value.type = Type::Object;
        cursor++; // {
        SkipWhitespace();
        if (cursor < end && *cursor == '}')
        {
            cursor++;
            return true;
        }
        while (cursor < end)
        {
            SkipWhitespace();
            if (cursor >= end || *cursor != '"')
            {
                return Fail("expected object key");
            }
            std::string key;
            if (!ParseString(key))
            {
                return false;
            }
            SkipWhitespace();
            if (cursor >= end || *cursor != ':')
            {
                return Fail("expected ':'");
            }
            cursor++;
            Value member;
            if (!ParseValue(member))
            {
                return false;
            }
            value.object[key] = std::move(member);
            SkipWhitespace();
            if (cursor >= end)
            {
                return Fail("unterminated object");
            }
            if (*cursor == ',')
            {
                cursor++;
                continue;
            }
            if (*cursor == '}')
            {
                cursor++;
                return true;
            }
            return Fail("expected ',' or '}'");
        }
        return Fail("unterminated object");
    }

    bool ParseArray(Value &value)
    {
        value = Value{};
        value.type = Type::Array;
        cursor++; // [
        SkipWhitespace();
        if (cursor < end && *cursor == ']')
        {
            cursor++;
            return true;
        }
        while (cursor < end)
        {
            Value element;
            if (!ParseValue(element))
            {
                return false;
            }
            value.array.push_back(std::move(element));
            SkipWhitespace();
            if (cursor >= end)
            {
                return Fail("unterminated array");
            }
            if (*cursor == ',')
            {
                cursor++;
                continue;
            }
            if (*cursor == ']')
            {
                cursor++;
                return true;
            }
            return Fail("expected ',' or ']'");
        }
        return Fail("unterminated array");
    }

    bool ParseString(std::string &out)
    {
        cursor++; // opening quote
        while (cursor < end)
        {
            const unsigned char c = (unsigned char)*cursor++;
            if (c == '"')
            {
                return true;
            }
            if (c == '\\')
            {
                if (cursor >= end)
                {
                    return Fail("unterminated escape");
                }
                const char escape = *cursor++;
                switch (escape)
                {
                case '"': out += '"'; break;
                case '\\': out += '\\'; break;
                case '/': out += '/'; break;
                case 'b': out += '\b'; break;
                case 'f': out += '\f'; break;
                case 'n': out += '\n'; break;
                case 'r': out += '\r'; break;
                case 't': out += '\t'; break;
                case 'u':
                {
                    if (end - cursor < 4)
                    {
                        return Fail("short unicode escape");
                    }
                    unsigned code = 0;
                    for (int i = 0; i < 4; i++)
                    {
                        const char digit = *cursor++;
                        code <<= 4;
                        if (digit >= '0' && digit <= '9')
                        {
                            code |= (unsigned)(digit - '0');
                        }
                        else if (digit >= 'a' && digit <= 'f')
                        {
                            code |= (unsigned)(digit - 'a' + 10);
                        }
                        else if (digit >= 'A' && digit <= 'F')
                        {
                            code |= (unsigned)(digit - 'A' + 10);
                        }
                        else
                        {
                            return Fail("bad unicode escape");
                        }
                    }
                    // The game's names/dates are ASCII; enough for the animation format.
                    if (code < 0x80)
                    {
                        out += (char)code;
                    }
                    else
                    {
                        out += '?';
                    }
                    break;
                }
                default:
                    return Fail("bad escape");
                }
            }
            else
            {
                out += (char)c;
            }
        }
        return Fail("unterminated string");
    }

    bool ParseNumber(Value &value)
    {
        const char *start = cursor;
        if (*cursor == '-')
        {
            cursor++;
        }
        while (cursor < end && *cursor >= '0' && *cursor <= '9')
        {
            cursor++;
        }
        if (cursor < end && *cursor == '.')
        {
            cursor++;
            while (cursor < end && *cursor >= '0' && *cursor <= '9')
            {
                cursor++;
            }
        }
        if (cursor < end && (*cursor == 'e' || *cursor == 'E'))
        {
            cursor++;
            if (cursor < end && (*cursor == '+' || *cursor == '-'))
            {
                cursor++;
            }
            while (cursor < end && *cursor >= '0' && *cursor <= '9')
            {
                cursor++;
            }
        }
        const std::string number(start, cursor);
        char *parsedEnd = nullptr;
        value.type = Type::Number;
        value.number = strtod(number.c_str(), &parsedEnd);
        if (!parsedEnd || *parsedEnd)
        {
            return Fail("bad number");
        }
        return true;
    }
};
} // namespace

const Value *Value::Get(const std::string &key) const
{
    if (type != Type::Object)
    {
        return nullptr;
    }
    auto found = object.find(key);
    return found == object.end() ? nullptr : &found->second;
}

bool Value::Bool(bool fallback) const
{
    return type == Type::Boolean ? boolean : fallback;
}

int Value::Int(int fallback) const
{
    return type == Type::Number ? (int)number : fallback;
}

double Value::Number(double fallback) const
{
    return type == Type::Number ? number : fallback;
}

std::string Value::String(const std::string &fallback) const
{
    return type == Type::String ? text : fallback;
}

bool Parse(const std::string &text, Value &value, std::string &error)
{
    Parser parser;
    parser.cursor = text.data();
    parser.end = text.data() + text.size();
    if (!parser.ParseValue(value))
    {
        error = parser.error;
        return false;
    }
    parser.SkipWhitespace();
    if (parser.cursor != parser.end)
    {
        error = "trailing characters";
        return false;
    }
    return true;
}
} // namespace Json
