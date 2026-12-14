"""Generates the launcher icon PNGs (no third-party imaging deps).

Draws an iOS-style rounded-square with the app's blue-to-violet gradient and a
compass glyph, then downsamples with 4x supersampling so the edges stay clean.
"""
import struct
import zlib
import os

SIZES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

SS = 4  # supersample factor


def lerp(a, b, t):
    return a + (b - a) * t


def grad(t):
    """Blue -> violet gradient along the icon diagonal, in linear RGB."""
    if t < 0.5:
        k = t / 0.5
        return (lerp(0.43, 0.23, k), lerp(0.76, 0.48, k), lerp(1.0, 1.0, k))
    k = (t - 0.5) / 0.5
    return (lerp(0.23, 0.48, k), lerp(0.48, 0.36, k), lerp(1.0, 1.0, k))


def rounded_square(x, y, size, radius):
    """True if (x, y) is inside a rounded square of `size` with `radius`."""
    inset = radius
    if x < inset and y < inset:
        return (x - inset) ** 2 + (y - inset) ** 2 <= radius**2
    if x > size - inset and y < inset:
        return (x - (size - inset)) ** 2 + (y - inset) ** 2 <= radius**2
    if x < inset and y > size - inset:
        return (x - inset) ** 2 + (y - (size - inset)) ** 2 <= radius**2
    if x > size - inset and y > size - inset:
        return (x - (size - inset)) ** 2 + (y - (size - inset)) ** 2 <= radius**2
    return 0 <= x <= size and 0 <= y <= size


def compass_alpha(x, y, size):
    """Coverage of a downward needle plus a ring, in icon-relative space."""
    cx = cy = size / 2
    dx, dy = x - cx, y - cy
    # Outer ring
    r = (dx * dx + dy * dy) ** 0.5
    ring_outer, ring_inner = size * 0.27, size * 0.21
    if ring_inner <= r <= ring_outer:
        return 1.0
    # Needle: two triangles meeting at the centre (diamond, elongated on Y)
    nx, ny = dx / (size * 0.10), dy / (size * 0.22)
    if abs(nx) + abs(ny) <= 1.0:
        return 1.0
    return 0.0


def render(size):
    n = size * SS
    radius = n * 0.235
    px = []
    for j in range(n):
        row = []
        for i in range(n):
            if not rounded_square(i + 0.5, j + 0.5, n, radius):
                row.append((0.0, 0.0, 0.0, 0.0))
                continue
            t = ((i + j) / (2.0 * n))
            r, g, b = grad(t)
            # Soft top-left highlight, like glass catching light.
            hl = max(0.0, 1.0 - (((i / n - 0.3) ** 2 + (j / n - 0.25) ** 2) ** 0.5) / 0.55)
            r, g, b = (min(1.0, c + 0.28 * hl) for c in (r, g, b))
            if compass_alpha(i + 0.5, j + 0.5, n) > 0:
                r, g, b = 1.0, 1.0, 1.0
            row.append((r, g, b, 1.0))
        px.append(row)

    # Box-filter downsample.
    out = []
    for j in range(size):
        row = []
        for i in range(size):
            acc = [0.0, 0.0, 0.0, 0.0]
            for sj in range(SS):
                for si in range(SS):
                    p = px[j * SS + sj][i * SS + si]
                    for k in range(4):
                        acc[k] += p[k]
            n2 = SS * SS
            row.append(tuple(c / n2 for c in acc))
        out.append(row)
    return out


def to_png(path, pixels, size):
    raw = bytearray()
    for row in pixels:
        raw.append(0)
        for r, g, b, a in row:
            raw.append(int(max(0.0, min(1.0, r)) * 255))
            raw.append(int(max(0.0, min(1.0, g)) * 255))
            raw.append(int(max(0.0, min(1.0, b)) * 255))
            raw.append(int(max(0.0, min(1.0, a)) * 255))

    def chunk(kind, data):
        head = struct.pack(">I", len(data))
        body = kind + data
        return head + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as fh:
        fh.write(png)


def main():
    out_dir = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "icon")
    os.makedirs(out_dir, exist_ok=True)
    for name, size in SIZES.items():
        path = os.path.join(out_dir, f"ic_launcher_{name}.png")
        to_png(path, render(size), size)
        print(f"{path} {os.path.getsize(path)} bytes")


if __name__ == "__main__":
    main()
