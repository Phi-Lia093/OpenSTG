#pragma once

#include <map>
#include <string>
#include <vector>

// A small JSON reader, used by the animation files.
//
// The animation schema is nested (entries → sprites → clips → states → keyframes), which
// TOML's deliberately small reader cannot express. JSON also matches the shape the design
// document uses. This reader is intentionally strict and has no dependencies.
namespace Json
{
enum class Type
{
    Null,
    Boolean,
    Number,
    String,
    Array,
    Object,
};

struct Value
{
    Type type = Type::Null;
    bool boolean = false;
    double number = 0.0;
    std::string text;
    std::vector<Value> array;
    std::map<std::string, Value> object;

    bool IsNull() const { return type == Type::Null; }
    bool IsBool() const { return type == Type::Boolean; }
    bool IsNumber() const { return type == Type::Number; }
    bool IsString() const { return type == Type::String; }
    bool IsArray() const { return type == Type::Array; }
    bool IsObject() const { return type == Type::Object; }

    const Value *Get(const std::string &key) const;
    bool Bool(bool fallback = false) const;
    int Int(int fallback = 0) const;
    double Number(double fallback = 0.0) const;
    std::string String(const std::string &fallback) const;
};

bool Parse(const std::string &text, Value &value, std::string &error);
} // namespace Json
