"""Generate every app icon from the brand mark (guide v1.6): a bold white
«ن» on electric blue, its dot a glowing sun.

Needs: rsvg-convert (librsvg), Pillow, and Readex Pro Bold installed on the
machine (assets/fonts/ReadexPro-Bold.ttf).

    python3 tools/brand/make_icons.py

Writes the SVG masters to assets/brand/ and the platform icons into
android/, windows/ and web/.
"""
import io
import os
import subprocess

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
BLUE = '#2F5BFF'
VIOLET = '#6B4DFF'
SUN = '#FFC93C'

DEFS = (f'<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
        f'<stop offset="0" stop-color="{BLUE}"/><stop offset="1" stop-color="{VIOLET}"/></linearGradient>'
        f'<radialGradient id="glow"><stop offset="0" stop-color="{SUN}" stop-opacity=".75"/>'
        f'<stop offset="1" stop-color="{SUN}" stop-opacity="0"/></radialGradient></defs>')


def mark():
    """The letter نـ with a sun for its dot (320 box)."""
    return ('<text x="160" y="228" text-anchor="middle" font-family="Readex Pro" font-weight="700" '
            'font-size="230" fill="#FFFFFF">ں</text>'
            '<circle cx="160" cy="92" r="52" fill="url(#glow)"/>'
            f'<circle cx="160" cy="92" r="24" fill="{SUN}"/>')


def scaled(inner, k, dy=0):
    return f'<g transform="translate(160 {160 + dy}) scale({k}) translate(-160 -160)">{inner}</g>'


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="320" height="320" viewBox="0 0 320 320">{body}</svg>'


MASTERS = {
    # Rounded app icon (legacy Android, Windows, favicon, in-app logo).
    'icon-rounded.svg': svg(f'{DEFS}<rect width="320" height="320" rx="72" fill="url(#g)"/>{mark()}'),
    # Full-bleed square (web maskable): mark inside the 80% safe circle.
    'icon-maskable.svg': svg(f'{DEFS}<rect width="320" height="320" fill="url(#g)"/>' + scaled(mark(), 0.78, 0)),
    # Android adaptive foreground: transparent, on the blue background colour;
    # scaled to fit inside the circular mask (72/108 of the canvas).
    'icon-foreground.svg': svg(DEFS + scaled(mark(), 0.64, 0)),
}


def render(svg_text, px):
    png = subprocess.run(['rsvg-convert', '-w', str(px), '-h', str(px)],
                         input=svg_text.encode(), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(png)).convert('RGBA')


def save(img, rel, size=None):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if size:
        img = img.resize((size, size), Image.LANCZOS)
    img.save(path)


def main():
    for name, text in MASTERS.items():
        with open(os.path.join(ROOT, 'assets/brand', name), 'w', encoding='utf-8') as f:
            f.write(text)
    rounded = render(MASTERS['icon-rounded.svg'], 1024)
    maskable = render(MASTERS['icon-maskable.svg'], 1024)
    fg = render(MASTERS['icon-foreground.svg'], 1024)

    save(rounded, 'assets/brand/logo.png', 512)

    # Android: legacy icons + adaptive icon (API 26+).
    res = 'android/app/src/main/res'
    for d, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
        save(rounded, f'{res}/mipmap-{d}/ic_launcher.png', px)
        save(fg, f'{res}/mipmap-{d}/ic_launcher_foreground.png', int(px * 108 / 48))

    # Web.
    save(rounded, 'web/favicon.png', 64)
    save(rounded, 'web/icons/Icon-192.png', 192)
    save(rounded, 'web/icons/Icon-512.png', 512)
    save(maskable, 'web/icons/Icon-maskable-192.png', 192)
    save(maskable, 'web/icons/Icon-maskable-512.png', 512)

    # Windows.
    rounded.resize((256, 256), Image.LANCZOS).save(
        os.path.join(ROOT, 'windows/runner/resources/app_icon.ico'),
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print('icons written')


if __name__ == '__main__':
    main()
