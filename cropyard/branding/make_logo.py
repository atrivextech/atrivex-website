"""Generates the CropYard icon + logo SVGs. Run: python3 make_logo.py"""
import math

def grain(cx, cy, angle, rx=26, ry=50):
    return (f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx}" ry="{ry}" transform="rotate({angle:.1f} {cx:.1f} {cy:.1f})" '
            f'fill="url(#grain)" stroke="#E08A00" stroke-width="5"/>')

def paddy(x0=512, y0=800, x1=540, y1=250):
    # stem as a quadratic curve; grains alternate left/right along the top 60%
    parts = [f'<path d="M{x0} {y0} Q{x0+10} {(y0+y1)/2} {x1} {y1}" stroke="#7CB342" stroke-width="16" fill="none" stroke-linecap="round"/>']
    for i in range(9):
        t = 0.38 + i * 0.07
        # point on quadratic bezier
        cx = (1-t)**2*x0 + 2*(1-t)*t*(x0+10) + t*t*x1
        cy = (1-t)**2*y0 + 2*(1-t)*t*((y0+y1)/2) + t*t*y1
        side = -1 if i % 2 == 0 else 1
        parts.append(grain(cx + side*30, cy, side*28))
    parts.append(grain(x1+4, y1-30, 6, 24, 46))  # tip grain
    return ''.join(parts)

def areca(cx=345, cy=455):
    stalk = f'<path d="M500 800 Q455 640 {cx+30} {cy+40}" stroke="#689F38" stroke-width="14" fill="none" stroke-linecap="round"/>'
    nuts = [(0,0),(-62,28),(58,30),(-30,-52),(32,-50),(0,62)]
    out = [stalk]
    for dx, dy in nuts:
        x, y = cx+dx, cy+dy
        out.append(f'<circle cx="{x}" cy="{y}" r="40" fill="url(#areca)" stroke="#C25E00" stroke-width="5"/>')
        out.append(f'<path d="M{x-14} {y-34} Q{x} {y-56} {x+14} {y-34} Z" fill="#558B2F"/>')
        out.append(f'<ellipse cx="{x-12}" cy="{y-10}" rx="10" ry="7" fill="#FFE0B2" opacity=".7"/>')
    return ''.join(out)

def chilli():
    stem = '<path d="M528 800 Q585 650 650 480" stroke="#689F38" stroke-width="14" fill="none" stroke-linecap="round"/>'
    pod = ('<path d="M650 470 C 720 470, 770 520, 790 600 C 805 665, 790 730, 760 770 '
           'C 770 700, 745 620, 690 575 C 660 552, 630 520, 650 470 Z" fill="url(#chilli)" stroke="#9E1B1B" stroke-width="6"/>')
    shine = '<path d="M690 505 C 735 520, 760 560, 770 610" stroke="#FFCDD2" stroke-width="9" fill="none" stroke-linecap="round" opacity=".7"/>'
    cap = '<path d="M628 482 Q650 440 690 470 Q668 500 628 482 Z" fill="#2E7D32"/>'
    # scaled down a little around the cap so the tip stays above the field
    return stem + f'<g transform="translate(650 470) scale(0.82) translate(-650 -470)">{pod}{shine}{cap}</g>'

def leaves():
    return ('<path d="M505 800 C 400 780, 330 720, 300 650 C 390 660, 470 715, 505 800 Z" fill="#388E3C"/>'
            '<path d="M520 800 C 620 780, 700 730, 735 665 C 640 670, 560 720, 520 800 Z" fill="#43A047"/>')

DEFS = '''<defs>
  <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#FFF8E1"/><stop offset=".62" stop-color="#FFE7A3"/></linearGradient>
  <radialGradient id="sun" cx=".5" cy=".45" r=".6">
    <stop offset="0" stop-color="#FFD54F"/><stop offset="1" stop-color="#FF9F00"/></radialGradient>
  <linearGradient id="grain" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#FFE57F"/><stop offset="1" stop-color="#F9A825"/></linearGradient>
  <radialGradient id="areca" cx=".35" cy=".35" r=".75">
    <stop offset="0" stop-color="#FFC046"/><stop offset="1" stop-color="#EF6C00"/></radialGradient>
  <linearGradient id="chilli" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#FF5252"/><stop offset="1" stop-color="#C62828"/></linearGradient>
  <clipPath id="front"><path d="M-1000 800 L0 800 C 300 735, 724 735, 1024 800 L2024 800 V2024 H-1000 Z"/></clipPath>
</defs>'''

def crops():
    return leaves() + areca() + chilli() + paddy()

def background():
    furrows = ''.join(
        f'<line x1="{512 + (x-512)*0.08:.0f}" y1="742" x2="{x}" y2="1040" stroke="#2E7D32" stroke-width="12" opacity=".55"/>'
        for x in range(-300, 1400, 170))
    return (
        # Shapes extend far beyond the canvas so the scene still fills the frame when scaled down
        # (Android adaptive icons); the square icon simply crops them.
        '<rect x="-1000" y="-1000" width="3024" height="1720" fill="#FFF8E1"/>'
        '<rect width="1024" height="1024" fill="url(#sky)"/>'
        '<circle cx="512" cy="470" r="250" fill="url(#sun)"/>'
        '<path d="M-1000 720 L0 720 C 260 640, 764 640, 1024 720 L2024 720 V2024 H-1000 Z" fill="#2E7D32"/>'
        '<path d="M-1000 800 L0 800 C 300 735, 724 735, 1024 800 L2024 800 V2024 H-1000 Z" fill="#4CAF50"/>'
        f'<g clip-path="url(#front)">{furrows}</g>')

def scene():
    return background() + crops()

def _old_scene():
    furrows = ''.join(
        f'<line x1="{512 + (x-512)*0.08:.0f}" y1="742" x2="{x}" y2="1040" stroke="#2E7D32" stroke-width="12" opacity=".55"/>'
        for x in range(-300, 1400, 170))
    return (
        '<rect width="1024" height="1024" fill="url(#sky)"/>'
        '<circle cx="512" cy="470" r="250" fill="url(#sun)"/>'
        '<path d="M0 720 C 260 640, 764 640, 1024 720 V1024 H0 Z" fill="#2E7D32"/>'
        '<path d="M0 800 C 300 735, 724 735, 1024 800 V1024 H0 Z" fill="#4CAF50"/>'
        f'<g clip-path="url(#front)">{furrows}</g>'
        + leaves() + areca() + chilli() + paddy()
    )

icon = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">{DEFS}{scene()}</svg>'
open('logo/cropyard-icon.svg', 'w').write(icon)

# Rounded version for web / documents (stores apply their own mask to the square icon).
rounded = icon.replace('<defs>', '<defs><clipPath id="r"><rect width="1024" height="1024" rx="230"/></clipPath>', 1) \
              .replace(DEFS + scene(), DEFS.replace('<defs>', '<defs><clipPath id="r"><rect width="1024" height="1024" rx="230"/></clipPath>', 1) + f'<g clip-path="url(#r)">{scene()}</g>')
open('logo/cropyard-icon-rounded.svg', 'w').write(rounded)

# Horizontal logo: icon + wordmark + tagline.
logo = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2400 760" width="2400" height="760">
{DEFS.replace('<defs>', '<defs><clipPath id="r"><rect width="1024" height="1024" rx="230"/></clipPath>', 1)}
<g transform="translate(40 60) scale(0.625)"><g clip-path="url(#r)">{scene()}</g></g
><text x="760" y="440" font-family="Inter, 'Inter Display', sans-serif" font-weight="800" font-size="300" letter-spacing="-6"
  ><tspan fill="#1B7F3B">Crop</tspan><tspan fill="#E08A00">Yard</tspan></text>
<text x="770" y="560" font-family="Inter, sans-serif" font-weight="500" font-size="74" fill="#4E5B4F">Your market yard, in your pocket.</text>
</svg>'''
open('logo/cropyard-logo-horizontal.svg', 'w').write(logo)
# Android adaptive icon: only the centre 66% of a 108dp layer is visible, so scale into the safe zone.
SAFE = 'translate(512 512) scale(0.64) translate(-512 -512)'
open('logo/android-adaptive-foreground.svg','w').write(
    f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">{DEFS}<g transform="{SAFE}">{crops()}</g></svg>')
open('logo/android-adaptive-background.svg','w').write(
    f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">{DEFS}'
    f'<g transform="{SAFE}">{background()}</g></svg>')
# Play Store feature graphic 1024x500
open('logo/play-feature-graphic.svg','w').write(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 500" width="1024" height="500">{DEFS}
<rect width="1024" height="500" fill="url(#sky)"/>
<path d="M0 400 C 300 350, 724 350, 1024 400 V500 H0 Z" fill="#4CAF50"/>
<g transform="translate(60 70) scale(0.35)"><g clip-path="url(#r)">{scene()}</g></g>
<text x="470" y="215" font-family="Inter, sans-serif" font-weight="800" font-size="100" letter-spacing="-3"><tspan fill="#1B7F3B">Crop</tspan><tspan fill="#E08A00">Yard</tspan></text>
<text x="474" y="275" font-family="Inter, sans-serif" font-weight="500" font-size="30" fill="#3E4A3F">Your market yard, in your pocket.</text>
<text x="474" y="322" font-family="Inter, sans-serif" font-weight="600" font-size="24" fill="#1B7F3B">ಕನ್ನಡ · हिन्दी · English · தமிழ் · తెలుగు</text>
</svg>'''.replace('<defs>', '<defs><clipPath id="r"><rect width="1024" height="1024" rx="230"/></clipPath>', 1))
print('ok')
