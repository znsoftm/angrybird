#!/usr/bin/env python3
"""Generate the angrybird app icon (一只愤怒的小鸟) and export every size the
project needs.

Sources of truth: this script.  Outputs:
  assets/branding/app_icon.svg             master artwork (rounded square, opaque)
  assets/branding/app_icon_1024.png        master raster
  assets/branding/png/icon_{16..512}.png   16/32/48/64/128/256/512 exports
  assets/branding/app_icon.ico             Windows multi-size icon
  assets/branding/app_icon.icns            macOS icon
  android/app/src/main/res/mipmap-*/ic_launcher.png              legacy launcher icon
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png   adaptive foreground
  android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml     adaptive icon
  web/favicon.png, web/icons/Icon-*.png    web / PWA icons

Run:  python3 tools/gen_icon.py
Needs: rsvg-convert (librsvg2-bin) and Pillow.
"""
import os
import struct
import subprocess
import tempfile

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRAND = os.path.join(ROOT, "assets", "branding")
PNG_DIR = os.path.join(BRAND, "png")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
WEB = os.path.join(ROOT, "web")

# ---------------------------------------------------------------- palette
# Same colours the in-game red bird is painted with (lib/game/painter.dart).
BODY = "#E23B2E"
DARK = "#8E1B12"
BELLY = "#F9E4C8"
BEAK = "#FF9B1F"
BEAK_LINE = "#B86A00"
INK = "#1B1B1F"
SKY_TOP = "#5FBDF0"
SKY_MID = "#93DBF9"
SKY_BOT = "#DDF4FF"
GRASS_TOP = "#8FD86E"
GRASS_BOT = "#5FB547"
GRASS_EDGE = "#3E9B33"


def bird_group(r_units: float, cx: float, cy: float) -> str:
    """The red bird, drawn around (0,0) with body radius 1 unit."""
    return f"""
  <g transform="translate({cx} {cy}) scale({r_units})">
    <!-- 尾羽 -->
    <path d="M -0.82 -0.28 L -1.36 -0.5 L -1.08 -0.06 L -1.38 0.12 L -0.86 0.28 Z" fill="{DARK}"/>
    <!-- 头顶羽毛 -->
    <path d="M -0.18 -0.86 L -0.02 -1.32 L 0.22 -0.9 Z" fill="{BODY}" stroke="{DARK}" stroke-width="0.09" stroke-linejoin="round"/>
    <path d="M 0.1 -0.88 L 0.42 -1.22 L 0.46 -0.78 Z" fill="{BODY}" stroke="{DARK}" stroke-width="0.09" stroke-linejoin="round"/>
    <!-- 身体 -->
    <circle cx="0" cy="0" r="1" fill="{BODY}"/>
    <!-- 肚皮 -->
    <ellipse cx="0" cy="0.46" rx="0.65" ry="0.43" fill="{BELLY}"/>
    <!-- 轮廓 -->
    <circle cx="0" cy="0" r="1" fill="none" stroke="{DARK}" stroke-width="0.11"/>
    <!-- 高光 -->
    <circle cx="-0.4" cy="-0.52" r="0.2" fill="#FFFFFF" opacity="0.26"/>
    <!-- 眼睛 -->
    <circle cx="0.2" cy="-0.26" r="0.26" fill="#FFFFFF"/>
    <circle cx="0.66" cy="-0.2" r="0.24" fill="#FFFFFF"/>
    <circle cx="0.27" cy="-0.26" r="0.12" fill="{INK}"/>
    <circle cx="0.73" cy="-0.2" r="0.11" fill="{INK}"/>
    <!-- 怒眉 -->
    <line x1="-0.04" y1="-0.7" x2="0.44" y2="-0.47" stroke="{INK}" stroke-width="0.16" stroke-linecap="round"/>
    <line x1="0.5" y1="-0.47" x2="0.96" y2="-0.64" stroke="{INK}" stroke-width="0.16" stroke-linecap="round"/>
    <!-- 嘴 -->
    <path d="M 0.76 -0.1 L 1.42 0.08 L 0.76 0.3 Z" fill="{BEAK}" stroke="{BEAK_LINE}" stroke-width="0.05" stroke-linejoin="round"/>
    <line x1="0.82" y1="0.1" x2="1.28" y2="0.085" stroke="{BEAK_LINE}" stroke-width="0.055" stroke-linecap="round"/>
  </g>"""


def full_svg(rounded: bool = True) -> str:
    """Opaque, full-bleed app icon (rounded corners for the legacy launcher icon)."""
    clip = ('<clipPath id="card"><rect x="0" y="0" width="1024" height="1024" '
            'rx="232" ry="232"/></clipPath>') if rounded else ""
    open_g = '<g clip-path="url(#card)">' if rounded else "<g>"
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{SKY_TOP}"/>
      <stop offset="0.55" stop-color="{SKY_MID}"/>
      <stop offset="1" stop-color="{SKY_BOT}"/>
    </linearGradient>
    <linearGradient id="grass" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{GRASS_TOP}"/>
      <stop offset="1" stop-color="{GRASS_BOT}"/>
    </linearGradient>
    {clip}
  </defs>
  {open_g}
    <rect width="1024" height="1024" fill="url(#sky)"/>
    <!-- 太阳光晕 -->
    <circle cx="806" cy="176" r="200" fill="#FFF4B8" opacity="0.30"/>
    <circle cx="806" cy="176" r="116" fill="#FFF6C9" opacity="0.55"/>
    <!-- 草地 -->
    <path d="M -20 884 Q 512 848 1044 884 L 1044 1044 L -20 1044 Z" fill="url(#grass)"/>
    <path d="M -20 884 Q 512 848 1044 884" fill="none" stroke="{GRASS_EDGE}" stroke-width="20" opacity="0.55"/>
    <!-- 影子 -->
    <ellipse cx="496" cy="896" rx="330" ry="46" fill="#1B3A1E" opacity="0.20"/>
    {bird_group(290, 490, 524)}
  </g>
</svg>
"""


def foreground_svg() -> str:
    """Transparent adaptive-icon foreground: 108dp canvas, art inside the 66dp safe circle."""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="108" height="108" viewBox="0 0 108 108">
  {bird_group(23, 54, 55)}
</svg>
"""


# ---------------------------------------------------------------- rendering
def render(svg_text: str, size: int, out_png: str) -> None:
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False, encoding="utf-8") as fh:
        fh.write(svg_text)
        svg_path = fh.name
    try:
        subprocess.run(
            ["rsvg-convert", "-w", str(size), "-h", str(size), "-o", out_png, svg_path],
            check=True,
        )
    finally:
        os.unlink(svg_path)


def write_icns(png_paths: dict, out_path: str) -> None:
    """Minimal ICNS writer: PNG payloads under the modern type codes."""
    chunks = []
    for code, path in png_paths.items():
        data = open(path, "rb").read()
        chunks.append(code.encode("ascii") + struct.pack(">I", len(data) + 8) + data)
    body = b"".join(chunks)
    with open(out_path, "wb") as fh:
        fh.write(b"icns" + struct.pack(">I", len(body) + 8) + body)


def main() -> None:
    for d in (BRAND, PNG_DIR):
        os.makedirs(d, exist_ok=True)

    rounded = full_svg(True)
    square = full_svg(False)
    fg = foreground_svg()

    # master artwork
    with open(os.path.join(BRAND, "app_icon.svg"), "w", encoding="utf-8") as fh:
        fh.write(rounded)
    render(rounded, 1024, os.path.join(BRAND, "app_icon_1024.png"))

    # generic PNG size ladder (16 .. 512)
    for size in (16, 32, 48, 64, 128, 256, 512):
        render(rounded, size, os.path.join(PNG_DIR, f"icon_{size}.png"))

    # Android legacy launcher icons (48 / 72 / 96 / 144 / 192)
    mipmaps = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for bucket, px in mipmaps.items():
        out = os.path.join(RES, f"mipmap-{bucket}", "ic_launcher.png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        render(rounded, px, out)
        # adaptive foreground: 108dp canvas -> px = 108 * density
        fg_px = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}[bucket]
        render(fg, fg_px, os.path.join(RES, f"mipmap-{bucket}", "ic_launcher_foreground.png"))

    # Web / PWA icons
    render(rounded, 16, os.path.join(WEB, "favicon.png"))
    render(rounded, 192, os.path.join(WEB, "icons", "Icon-192.png"))
    render(rounded, 512, os.path.join(WEB, "icons", "Icon-512.png"))
    # maskable: full bleed square, art inside the central 80% circle
    render(square, 192, os.path.join(WEB, "icons", "Icon-maskable-192.png"))
    render(square, 512, os.path.join(WEB, "icons", "Icon-maskable-512.png"))

    # Windows .ico (16..256) and macOS .icns
    src = Image.open(os.path.join(BRAND, "app_icon_1024.png")).convert("RGBA")
    ico_sizes = [(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    src.resize((256, 256), Image.LANCZOS).save(
        os.path.join(BRAND, "app_icon.ico"), format="ICO", sizes=ico_sizes
    )
    icns_map = {
        "ic07": 128, "ic08": 256, "ic09": 512, "ic10": 1024,
        "ic11": 32, "ic12": 64, "ic13": 256, "ic14": 512,
    }
    tmp_pngs = {}
    with tempfile.TemporaryDirectory() as td:
        for code, px in icns_map.items():
            p = os.path.join(td, f"{code}_{px}.png")
            render(rounded, px, p)
            tmp_pngs[code] = p
        write_icns(tmp_pngs, os.path.join(BRAND, "app_icon.icns"))

    print("icon generated")


if __name__ == "__main__":
    main()
