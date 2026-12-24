"""Writes a height x width x 3 or 4 array of 0..1 values as a PNG, without needing PIL."""
import struct
import zlib
import numpy as np


def write_png(path, img):
    px = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w, c = px.shape
    raw = b"".join(b"\0" + px[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6 if c == 4 else 2, 0, 0, 0)) +
                chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
