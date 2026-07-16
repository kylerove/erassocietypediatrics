#!/usr/bin/env python3
"""Bundle PNG-compressed favicon images into a standards-compliant ICO file."""

from __future__ import annotations

import argparse
import struct
from pathlib import Path


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


def png_dimensions(payload: bytes) -> tuple[int, int]:
    if not payload.startswith(PNG_SIGNATURE) or payload[12:16] != b"IHDR":
        raise ValueError("input is not a PNG with an IHDR chunk")
    return struct.unpack(">II", payload[16:24])


def build_ico(inputs: list[Path], output: Path) -> None:
    images: list[tuple[int, int, bytes]] = []
    for path in inputs:
        payload = path.read_bytes()
        width, height = png_dimensions(payload)
        if width != height or width > 256:
            raise ValueError(f"{path}: favicon entries must be square and at most 256 px")
        images.append((width, height, payload))

    header = struct.pack("<HHH", 0, 1, len(images))
    offset = len(header) + 16 * len(images)
    directory = bytearray()
    payloads = bytearray()
    for width, height, payload in images:
        directory.extend(
            struct.pack(
                "<BBBBHHII",
                0 if width == 256 else width,
                0 if height == 256 else height,
                0,
                0,
                1,
                32,
                len(payload),
                offset,
            )
        )
        payloads.extend(payload)
        offset += len(payload)

    output.write_bytes(header + directory + payloads)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    parser.add_argument("inputs", nargs="+", type=Path)
    args = parser.parse_args()
    build_ico(args.inputs, args.output)


if __name__ == "__main__":
    main()
