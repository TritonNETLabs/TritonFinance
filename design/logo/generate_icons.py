#!/usr/bin/env python3
"""Generates every Triton Finance logo and icon file from one drawing.

The mark is a wallet drawn as one rounded line, in the stroke weight and
gradient of the TritonDrive logo. Edit the geometry below, then run from the
repository root (needs rsvg-convert and Pillow):

  docker run --rm -v "$PWD:/repo" -w /repo debian:trixie-slim sh -c \
    "apt-get update -qq && apt-get install -y -qq --no-install-recommends librsvg2-bin python3-pil >/dev/null && python3 design/logo/generate_icons.py"

docs/llm-guides/branding.md lists the files it writes and why each one is
drawn the way it is.
"""

import io
import subprocess
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]

# Shared with TritonDrive: top to bottom, teal to indigo.
GRADIENT = ("#16e9d8", "#3ab3e2", "#5e76ec")
PWA_BACKGROUND = "#F9F9F9"  # the PWA manifest's background_color
LIGHT_TILE = "#FFFFFF"
DARK_TILE = "#0E1525"

# Drawn on a 128-unit canvas; the mark occupies the 94-unit square from 17 to
# 111, like TritonDrive's. The wallet's outline spans 90 x 64 units around the
# centre (64, 64), stroke included.
MARK_BOX = (17, 17, 94, 94)
ART_WIDTH = 90
FULL = {
    "stroke": 6,
    "shapes": '<rect x="22" y="35" width="84" height="58" rx="14"/>'
    '<path d="M106 53H86a11 11 0 0 0 0 22h20M36 58h26M36 70h18M86 64h0"/>',
}
# Below about 28 px the two bars and the clasp merge, so small renders drop a
# bar and use a heavier line.
SMALL = {
    "stroke": 8,
    "shapes": '<rect x="23" y="36" width="82" height="56" rx="13"/>'
    '<path d="M105 53H87a11 11 0 0 0 0 22h18M37 64h22M87 64h0"/>',
}
SMALL_BELOW_PX = 28


def _gradient(gradient_id):
    top, middle, bottom = GRADIENT
    return (
        f'<linearGradient id="{gradient_id}" gradientUnits="userSpaceOnUse" x1="0" y1="35" x2="0" y2="93">'
        f'<stop offset="0" stop-color="{top}"/><stop offset="0.5" stop-color="{middle}"/>'
        f'<stop offset="1" stop-color="{bottom}"/></linearGradient>'
    )


def _mark_group(variant, color):
    paint = "url(#tf)" if color is None else color
    return (
        f'<g fill="none" stroke="{paint}" stroke-width="{variant["stroke"]}" '
        f'stroke-linecap="round" stroke-linejoin="round">{variant["shapes"]}</g>'
    )


def mark_svg(variant=FULL, color=None, size=128, label="Triton Finance"):
    """The bare mark on a transparent background; color=None draws the gradient."""
    defs = "" if color else f"<defs>{_gradient('tf')}</defs>"
    box = " ".join(str(n) for n in MARK_BOX)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="{box}" '
        f'role="img" aria-label="{label}">{defs}{_mark_group(variant, color)}</svg>\n'
    )


def icon_svg(art, background=None, tile=None, color=None, variant=FULL):
    """The mark centred on a 1000-unit canvas, its outline `art` wide (a fraction).

    `background` fills the whole canvas; `tile` = (inset, radius, fill) draws a
    rounded tile instead, leaving the corners transparent.
    """
    scale = art * 1000 / ART_WIDTH
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="1000" viewBox="0 0 1000 1000">']
    if color is None:
        parts.append(f"<defs>{_gradient('tf')}</defs>")
    if background:
        parts.append(f'<rect width="1000" height="1000" fill="{background}"/>')
    if tile:
        inset, radius, fill = tile
        side = 1000 - 2 * inset
        parts.append(f'<rect x="{inset}" y="{inset}" width="{side}" height="{side}" rx="{radius}" fill="{fill}"/>')
    parts.append(f'<g transform="translate(500 500) scale({scale:.4f}) translate(-64 -64)">{_mark_group(variant, color)}</g>')
    parts.append("</svg>")
    return "".join(parts)


def render(svg, size):
    png = subprocess.run(
        ["rsvg-convert", "-w", str(size), "-h", str(size), "-f", "png"],
        input=svg.encode(), capture_output=True, check=True,
    ).stdout
    return Image.open(io.BytesIO(png)).convert("RGBA")


def icon(size, art, **options):
    variant = SMALL if size * art < SMALL_BELOW_PX else FULL
    return render(icon_svg(art, variant=variant, **options), size)


def save_png(image, path, opaque=False):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    (image.convert("RGB") if opaque else image).save(path, optimize=True)


def write_svg(path, svg):
    (ROOT / path).write_text(svg, encoding="utf-8", newline="\n")


# Icon recipes. `art` is the outline's width as a share of the canvas.
# Square app icons: iOS and launchers crop to their own shape, so the mark
# keeps a wide margin. Maskable icons keep the whole outline inside the 80%
# circle that every launcher shape preserves (the outline's diagonal is 1.23
# times its width).
APP = {"art": 0.62, "background": LIGHT_TILE}
PWA = {"art": 0.62, "background": PWA_BACKGROUND}
PWA_MASKABLE = {"art": 0.56, "background": PWA_BACKGROUND}
MASKABLE = {"art": 0.56, "background": LIGHT_TILE}
# macOS draws no tile of its own: Apple's grid puts an 824-unit rounded tile on
# a 1024 canvas.
MAC_TILE = {"art": 0.5, "tile": (98, 180, LIGHT_TILE)}
BADGE = {"art": 0.64, "tile": (0, 220, DARK_TILE)}
# Android's adaptive foreground: ic_launcher.xml insets it 16% on each side,
# and the outline must stay inside the launcher's 66 dp circle of the 108 dp
# canvas.
ANDROID_FOREGROUND = {"art": 0.70}
# Launchers before Android 8 show the legacy icon as drawn, with no tile.
LEGACY_LAUNCHER_ART = 0.84


def main():
    full = mark_svg()
    for path in (
        "design/logo/triton-finance-mark.svg",
        "app/assets/images/logomark.svg",
        "app/assets/images/logomark-color.svg",
        "public/logo-offline.svg",
        "desktop/src/assets/logomark.svg",
        "mobile/assets/images/logomark.svg",
    ):
        write_svg(path, full)
    write_svg("design/logo/triton-finance-mark-small.svg", mark_svg(SMALL))
    write_svg("public/safari-pinned-tab.svg", mark_svg(color="#000000", size=512))

    # Web app and PWA
    save_png(icon(72, **BADGE), "app/assets/images/logo-color.png")
    for size, path in ((16, "public/favicon-16x16.png"), (32, "public/favicon-32x32.png")):
        save_png(icon(size, 0.98), path)
    favicon = [icon(size, 0.98) for size in (16, 32, 48, 256)]
    favicon[-1].save(ROOT / "public/favicon.ico", sizes=[im.size for im in favicon], append_images=favicon[:-1])
    save_png(icon(180, **PWA), "public/apple-touch-icon.png", opaque=True)
    save_png(icon(192, **PWA), "public/android-chrome-192x192.png", opaque=True)
    save_png(icon(512, **PWA), "public/android-chrome-512x512.png", opaque=True)
    save_png(icon(512, **PWA), "public/logo-pwa.png", opaque=True)
    save_png(icon(512, **PWA_MASKABLE), "public/logo-pwa-maskable.png", opaque=True)
    save_png(icon(152, **PWA), "public/mstile-150x150.png", opaque=True)

    # Desktop (Tauri): one tiled drawing for every size, as `tauri icon` would make
    desktop = "desktop/src-tauri/icons"
    for size, name in (
        (32, "32x32.png"), (64, "64x64.png"), (128, "128x128.png"), (256, "128x128@2x.png"),
        (512, "icon.png"), (30, "Square30x30Logo.png"), (44, "Square44x44Logo.png"),
        (71, "Square71x71Logo.png"), (89, "Square89x89Logo.png"), (107, "Square107x107Logo.png"),
        (142, "Square142x142Logo.png"), (150, "Square150x150Logo.png"), (284, "Square284x284Logo.png"),
        (310, "Square310x310Logo.png"), (50, "StoreLogo.png"),
    ):
        save_png(icon(size, **MAC_TILE), f"{desktop}/{name}")
    ico = [icon(size, **MAC_TILE) for size in (16, 24, 32, 48, 64, 256)]
    ico[-1].save(ROOT / desktop / "icon.ico", sizes=[im.size for im in ico], append_images=ico[:-1])
    icns = [icon(size, **MAC_TILE) for size in (16, 32, 64, 128, 256, 512, 1024)]
    icns[-1].save(ROOT / desktop / "icon.icns", append_images=icns[:-1])

    # Mobile (Flutter): the sources flutter_launcher_icons reads, plus what it generated from them
    # Transparent: flutter_launcher_icons fills iOS icons with white (remove_alpha_ios)
    # and cuts Android's adaptive foreground from it; iOS adds its own dark backdrop.
    save_png(icon(1024, APP["art"]), "mobile/assets/icon/app_icon.png")
    save_png(icon(1024, APP["art"]), "mobile/assets/icon/app_icon_dark.png")
    save_png(icon(1024, APP["art"], background="#000000", color="#FFFFFF"), "mobile/assets/icon/app_icon_tinted.png", opaque=True)
    ios = "mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset"
    for points, scales in (
        ("20x20", (1, 2, 3)), ("29x29", (1, 2, 3)), ("40x40", (1, 2, 3)), ("50x50", (1, 2)),
        ("57x57", (1, 2)), ("60x60", (2, 3)), ("72x72", (1, 2)), ("76x76", (1, 2)),
        ("83.5x83.5", (2,)), ("1024x1024", (1,)),
    ):
        for scale in scales:
            size = round(float(points.split("x")[0]) * scale)
            save_png(icon(size, **APP), f"{ios}/Icon-App-{points}@{scale}x.png", opaque=True)
    res = "mobile/android/app/src/main/res"
    for density, launcher in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        save_png(icon(launcher, LEGACY_LAUNCHER_ART), f"{res}/mipmap-{density}/ic_launcher.png")
        save_png(icon(launcher * 9 // 4, **ANDROID_FOREGROUND), f"{res}/drawable-{density}/ic_launcher_foreground.png")
    save_png(icon(16, 0.98), "mobile/web/favicon.png")
    for size in (192, 512):
        save_png(icon(size, **APP), f"mobile/web/icons/Icon-{size}.png", opaque=True)
        save_png(icon(size, **MASKABLE), f"mobile/web/icons/Icon-maskable-{size}.png", opaque=True)


if __name__ == "__main__":
    main()
