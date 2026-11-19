"""Generate every app icon from the brand mark (Kufic seal + open book),
in slate and amber (guide v1.2).

Needs: rsvg-convert (librsvg), Pillow, and the fonts in assets/fonts installed
on the machine (the word «نور» is set in Reem Kufi Bold).

    python3 tools/brand/make_icons.py

Writes the SVG masters to assets/brand/ and the platform icons into
android/, windows/ and web/.
"""
import io
import os
import subprocess

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
BG = '#263241'  # slate
ACCENT = '#F2A93B'  # amber


def book(cx, top, w, col=ACCENT, bg=BG):
    s = w / 120
    d = (f'<g transform="translate({cx - 60 * s:.2f},{top:.2f}) scale({s:.4f})">'
         f'<path d="M60 14 C48 5 30 1 6 3 V43 C30 41 48 45 60 54 Z" fill="{col}"/>'
         f'<path d="M60 14 C72 5 90 1 114 3 V43 C90 41 72 45 60 54 Z" fill="{col}"/>'
         f'<path d="M4 47 C29 45 47 49 60 58 C73 49 91 45 116 47" fill="none" stroke="{col}" stroke-width="2.6" stroke-linecap="round"/>'
         f'<path d="M2 52 C28 50 46 54 60 63 C74 54 92 50 118 52" fill="none" stroke="{col}" stroke-width="2.6" stroke-linecap="round"/>'
         f'<path d="M60 15 V53" stroke="{bg}" stroke-width="2.2"/>')
    for y in (12, 19, 26, 33):
        d += (f'<path d="M14 {y + 1} C30 {y - 1} 44 {y + 1} 53 {y + 6}" fill="none" stroke="{bg}" stroke-width="1.6" stroke-linecap="round" opacity=".55"/>'
              f'<path d="M106 {y + 1} C90 {y - 1} 76 {y + 1} 67 {y + 6}" fill="none" stroke="{bg}" stroke-width="1.6" stroke-linecap="round" opacity=".55"/>')
    return d + '</g>'


def mark(bg=BG):
    """The seal: double frame, the word, and the book breaking the frame (320 box)."""
    return (f'<rect x="54" y="54" width="212" height="212" fill="none" stroke="{ACCENT}" stroke-width="10"/>'
            f'<rect x="72" y="72" width="176" height="176" fill="none" stroke="{ACCENT}" stroke-width="3"/>'
            f'<rect x="92" y="226" width="136" height="48" fill="{bg}"/>'
            f'<text x="160" y="182" text-anchor="middle" font-family="Reem Kufi" font-weight="700" font-size="100" fill="{ACCENT}">نور</text>'
            + book(160, 214, 128, bg=bg))


def scaled(inner, k, dy=0):
    return f'<g transform="translate(160 {160 + dy}) scale({k}) translate(-160 -160)">{inner}</g>'


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="320" height="320" viewBox="0 0 320 320">{body}</svg>'


MASTERS = {
    # Rounded app icon (legacy Android, Windows, favicon, in-app logo).
    'icon-rounded.svg': svg(f'<rect width="320" height="320" rx="72" fill="{BG}"/>{mark()}'),
    # Full-bleed square (web maskable): mark inside the 80% safe circle.
    'icon-maskable.svg': svg(f'<rect width="320" height="320" fill="{BG}"/>' + scaled(mark(), 0.78, -6)),
    # Android adaptive foreground: transparent; the whole square frame must fit inside
    # the circular mask (72/108 of the canvas), so the mark is scaled to 64%.
    'icon-foreground.svg': svg(scaled(mark(), 0.64, -5)),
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
