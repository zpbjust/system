"""Render opaque store and alternate icons from the app's vector terminal mark."""
from pathlib import Path
import io
import cairosvg
from PIL import Image

root = Path(__file__).resolve().parents[1] / 'System/Assets.xcassets'
for name, color in [('AppIcon', '#72e9ff'), ('IconViolet', '#ce7aff'), ('IconAmber', '#ffb83d'), ('IconEmerald', '#43ffb3')]:
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
    <defs><radialGradient id="bg"><stop stop-color="#173b50"/><stop offset="1" stop-color="#050d19"/></radialGradient><radialGradient id="halo"><stop stop-color="{color}" stop-opacity=".22"/><stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient></defs>
    <rect width="1024" height="1024" fill="url(#bg)"/><circle cx="512" cy="512" r="430" fill="url(#halo)"/>
    <g fill="none" stroke="{color}"><circle cx="512" cy="512" r="350" stroke-width="2" opacity=".22"/><circle cx="512" cy="512" r="307" stroke-width="8" opacity=".8" stroke-dasharray="700 110 330 790" transform="rotate(-60 512 512)"/><circle cx="512" cy="512" r="280" stroke-width="2" opacity=".3"/></g>
    <path d="M 555 244 L 335 531 H 493 L 447 775 L 699 464 H 538 Z" fill="{color}"/>
    <path d="M 225 170 H 170 V 225 M 799 170 H 854 V 225 M 225 854 H 170 V 799 M 799 854 H 854 V 799" fill="none" stroke="#bc75ee" stroke-width="7"/>
    </svg>'''
    folder = root / (name + '.appiconset')
    Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode()))).convert('RGB').save(folder / 'AppIcon.png')
print('Rendered 4 distinct opaque icons')
