#!/usr/bin/env python3
"""Draws the game's icon as SVG: a wind-up toy in a snow globe, in the ink-and-sticker style of the menus.
   python3 tools/icon/make.py <folder>   writes icon.svg (the whole thing), front.svg and back.svg (Android's two layers)."""
import math, sys
INK = "#2b1b3d"
def flake(x, y, r): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff"/>'
def star(x, y, r, fill, w=9):
    p = " ".join(f"{x + math.sin(math.pi * i / 5) * (r if i % 2 == 0 else r * .46):.1f},{y - math.cos(math.pi * i / 5) * (r if i % 2 == 0 else r * .46):.1f}" for i in range(10))
    return f'<polygon points="{p}" fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round"/>'

DEFS = f"""<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffcf5a"/><stop offset="1" stop-color="#ff7f5c"/></linearGradient>
<linearGradient id="air" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2f8fc4"/><stop offset="1" stop-color="#a4ecef"/></linearGradient>
<linearGradient id="wood" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b9683c"/><stop offset="1" stop-color="#84402b"/></linearGradient>
<linearGradient id="brass" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe27a"/><stop offset="1" stop-color="#f0a52c"/></linearGradient>
<clipPath id="glass"><circle cx="248" cy="214" r="172"/></clipPath>
</defs>"""

def back(size=512):
    c = size / 2
    rays = "".join(f'<polygon points="{c},{c} {c + size * math.cos(a - .13):.1f},{c + size * math.sin(a - .13):.1f} {c + size * math.cos(a + .13):.1f},{c + size * math.sin(a + .13):.1f}" fill="#fff" opacity=".2"/>'
        for a in (math.tau * i / 12 + .1 for i in range(12)))
    return f'<rect width="{size}" height="{size}" fill="url(#sky)"/>{rays}'

def globe():
    s = f'stroke="{INK}" stroke-linejoin="round" stroke-linecap="round"'
    key = f"""<g transform="translate(404 412)">
<rect x="-30" y="-13" width="52" height="26" fill="url(#brass)" {s} stroke-width="11"/>
<path d="M18 0 C22 -58 92 -66 92 -26 C92 -8 76 0 62 0 C76 0 92 8 92 26 C92 66 22 58 18 0Z" fill="url(#brass)" {s} stroke-width="12"/>
<circle cx="58" cy="-27" r="11" fill="{INK}"/><circle cx="58" cy="27" r="11" fill="{INK}"/></g>"""
    base = f"""<path d="M112 366 H384 L414 452 Q416 466 402 466 H94 Q80 466 82 452Z" fill="url(#wood)" {s} stroke-width="13"/>
<rect x="98" y="346" width="300" height="38" rx="19" fill="url(#brass)" {s} stroke-width="12"/>
<path d="M112 430 H384" stroke="#6b3022" stroke-width="7" stroke-linecap="round" opacity=".7"/>"""
    tree = lambda x, y, k, c: f'<g transform="translate({x} {y}) scale({k})"><path d="M0 -84 L44 -22 H24 L54 30 H-54 L-24 -22 H-44Z" fill="{c}" {s} stroke-width="{10 / k:.1f}"/><path d="M0 -84 L20 -56 Q0 -44 -20 -56Z" fill="#fff"/></g>'
    toy = f"""<path d="M158 400 Q160 304 248 304 Q336 304 338 400Z" fill="#e8474f" {s} stroke-width="11"/>
<circle cx="248" cy="340" r="11" fill="url(#brass)" {s} stroke-width="6"/>
<path d="M190 306 Q248 340 306 306 L300 330 Q248 358 196 330Z" fill="#ffc53d" {s} stroke-width="8"/>
<ellipse cx="248" cy="220" rx="102" ry="97" fill="#ffd3ae" {s} stroke-width="12"/>
<path d="M144 226 C132 108 210 92 262 104 C330 100 368 156 352 228 C338 210 332 190 326 176 C296 190 262 176 246 158 C226 186 184 190 168 184 C160 200 156 212 144 226Z" fill="#e8772e" {s} stroke-width="12"/>
<path d="M236 108 C230 78 252 62 276 68 C262 78 264 92 272 106Z" fill="#e8772e" {s} stroke-width="11"/>
<path d="M188 138 Q214 122 240 126" stroke="#ffb066" stroke-width="9" fill="none" stroke-linecap="round"/>
<ellipse cx="206" cy="232" rx="17" ry="23" fill="{INK}"/><ellipse cx="290" cy="232" rx="17" ry="23" fill="{INK}"/>
<circle cx="212" cy="223" r="7" fill="#fff"/><circle cx="296" cy="223" r="7" fill="#fff"/>
<ellipse cx="178" cy="264" rx="17" ry="11" fill="#ff8f7a" opacity=".8"/><ellipse cx="318" cy="264" rx="17" ry="11" fill="#ff8f7a" opacity=".8"/>
<path d="M222 264 Q248 296 274 264Z" fill="#8f2f3c" {s} stroke-width="8"/>"""
    inside = f"""<g clip-path="url(#glass)"><rect x="60" y="30" width="380" height="370" fill="url(#air)"/>
<circle cx="336" cy="104" r="34" fill="#fff6d8" opacity=".9"/>
{tree(112, 270, .92, "#2f9e7a")}{tree(394, 276, .84, "#27896c")}
<path d="M60 312 Q150 268 248 300 Q350 266 440 312 V400 H60Z" fill="#8bdc6c" {s} stroke-width="10"/>
{toy}
<path d="M60 372 Q160 346 248 366 Q340 344 440 372 V400 H60Z" fill="#fff"/>
{"".join(flake(*f) for f in [(120, 150, 9), (168, 92, 8), (98, 214, 7), (384, 178, 9), (300, 70, 7), (392, 226, 6), (226, 60, 6)])}</g>"""
    glass = f"""<circle cx="248" cy="214" r="172" fill="none" stroke="{INK}" stroke-width="14"/>
<path d="M112 178 A142 142 0 0 1 176 92" stroke="#fff" stroke-width="17" fill="none" stroke-linecap="round" opacity=".92"/>
<circle cx="105" cy="214" r="9" fill="#fff" opacity=".92"/>"""
    return key + inside + base + glass + star(248, 410, 30, "url(#brass)", 8)

def svg(body, size=512): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" width="{size}" height="{size}">{DEFS}{body}</svg>'

out = sys.argv[1]
frame = f'<clipPath id="card"><rect x="6" y="6" width="500" height="500" rx="112"/></clipPath>'
open(out + "/icon.svg", "w").write(svg(frame + f'<g clip-path="url(#card)">{back()}</g><rect x="12" y="12" width="488" height="488" rx="106" fill="none" stroke="{INK}" stroke-width="13"/><g transform="translate(256 256) scale(.9) translate(-262 -252)">{globe()}</g>'))
open(out + "/front.svg", "w").write(svg(f'<g transform="translate(256 256) scale(.6) translate(-262 -252)">{globe()}</g>'))
open(out + "/back.svg", "w").write(svg(back()))
