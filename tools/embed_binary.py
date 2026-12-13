"""Put a binary file into the executable as data, through an object file rather than a resource.

A resource script is a Windows feature: the same file would have to be embedded three different
ways for three platforms, and the data would be reachable only through the Windows API. An object
file with the bytes in a data section is what every linker already understands, and the code that
reads it is one `extern` array on every platform.

This writes a COFF object for the target the game is built for. The bytes are in `.rdata`, with
two external symbols naming its extent.

    python tools/embed_binary.py <input> <output.obj> [symbol]

The object is 64-bit x86 (AMD64), which is what this build is. On that architecture C symbols
carry no leading underscore, so the symbols are emitted with the names the C++ code declares.
"""

import struct
import sys
from pathlib import Path

# COFF, as every Windows linker reads it.
IMAGE_FILE_MACHINE_AMD64 = 0x8664
# Initialized data, readable. ALIGN_16BYTES is spelled in bits 20-23 of the characteristics.
SECTION_CHARACTERISTICS = 0x40000040 | 0x00500000  # initialized data, readable, 16-byte aligned
SYMBOL_EXTERNAL = 2

HEADER_SIZE = 20
SECTION_HEADER_SIZE = 40
SYMBOL_SIZE = 18


def align(value: int, boundary: int) -> int:
    return (value + boundary - 1) // boundary * boundary


def build(data: bytes, symbol: str) -> bytes:
    # AMD64 COFF external C symbols are not prefixed with an underscore.
    start_name = symbol
    end_name = f"{symbol}_end"

    section = b".rdata\x00\x00"
    raw_size = align(len(data), 16)
    payload = data + b"\x00" * (raw_size - len(data))

    # The symbol table follows the section data; the string table follows the symbol table.
    string_table = bytearray()  # names shorter than eight bytes go inline
    symbol_table_offset = HEADER_SIZE + SECTION_HEADER_SIZE + raw_size
    symbol_count = 2
    string_table_offset = symbol_table_offset + symbol_count * SYMBOL_SIZE

    symbols = bytearray()
    for name, value in ((start_name, 0), (end_name, len(data))):
        encoded = name.encode("ascii")
        if len(encoded) <= 8:
            symbols += encoded.ljust(8, b"\x00")
        else:
            symbols += b"\x00\x00\x00\x00" + struct.pack("<I", len(string_table) + 4)
            string_table += encoded + b"\x00"
        symbols += struct.pack("<IhHBB", value, 1, 0, SYMBOL_EXTERNAL, 0)
    strings = struct.pack("<I", len(string_table) + 4) + bytes(string_table)

    header = struct.pack(
        "<HHIIIHH",
        IMAGE_FILE_MACHINE_AMD64,
        1,               # sections
        0,               # timestamp
        symbol_table_offset,
        symbol_count,
        0,               # optional header size
        0,               # characteristics
    )
    section_header = struct.pack(
        "<8sIIIIIIHHI",
        section,
        len(data),       # virtual size
        0,               # virtual address
        raw_size,        # raw size
        HEADER_SIZE + SECTION_HEADER_SIZE,  # raw pointer
        0,               # relocations
        0,               # line numbers
        0,               # relocation count
        0,               # line number count
        SECTION_CHARACTERISTICS,
    )
    return header + section_header + payload + bytes(symbols) + strings


def main() -> int:
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    source = Path(sys.argv[1])
    target = Path(sys.argv[2])
    symbol = sys.argv[3] if len(sys.argv) > 3 else source.stem

    data = source.read_bytes()
    target.write_bytes(build(data, symbol))
    print(f"{source.name}: {len(data)} bytes -> {target.name} ({target.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
