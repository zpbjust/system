#!/usr/bin/env python3
"""Compose landscape store art from isolated native UI renders. Requires Pillow/CairoSVG."""
import base64,json,html
from pathlib import Path
import cairosvg
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[1]/'release-prep/2026-12-06'
OUT=ROOT/'promo';OUT.mkdir(exist_ok=True)
COPY={
 'zh-Hans':[
  ('home',['接入你的','人生升级系统'],'每日协议 · 经验等级 · 连续行动'),
  ('protocols',['为每一天','编写行动协议'],'自定义任务、难度与重复星期'),
  ('archive',['每次行动','都留下成长'],'经验、属性与成就，汇成宿主档案'),
  ('store',['用努力','兑换现实犒劳'],'设定自己的奖励，用行动积累积分')],
 'en-US':[
  ('home',['Your life.','New protocols.'],'Daily missions. Experience. Progress.'),
  ('protocols',['Write your','daily protocol.'],'Customize tasks, difficulty and repeat days.'),
  ('archive',['See your','growth unfold.'],'Experience, attributes and achievements.'),
  ('store',['Turn effort','into rewards.'],'Set personal rewards. Earn them with action.')]
}
def esc(v):return html.escape(v)
def make(device,locale,idx,scene,lines,subtitle):
 w,h=(2622,1206) if device=='iphone' else (2752,2064)
 if device=='iphone':tx,ty,fs,spacing=90,390,92,126;ix,iy,iw=825,240,1730;sy=700
 else:tx,ty,fs,spacing=120,270,103,115;ix,iy,iw=386,500,1980;sy=440
 shot=ROOT/'raw'/f'{device}-{scene}.png';im=Image.open(shot);ih=iw*im.height/im.width
 data=base64.b64encode(shot.read_bytes()).decode()
 note='原生界面 · 样例档案；部分展示内容需 Pro' if locale=='zh-Hans' else 'Native app • Sample archive • Some shown features require Pro'
 if locale=='en-US':note+=' • App UI: Simplified Chinese'
 grid=''.join(f'<path d="M {x} 0 V {h}"/>' for x in range(0,w,110))+''.join(f'<path d="M 0 {y} H {w}"/>' for y in range(0,h,110))
 svg=f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}" viewBox="0 0 {w} {h}">
 <defs><linearGradient id="bg" x2="1" y2="1"><stop stop-color="#061322"/><stop offset="1" stop-color="#090916"/></linearGradient><radialGradient id="halo"><stop stop-color="#1e5475" stop-opacity=".5"/><stop offset="1" stop-color="#0b1625" stop-opacity="0"/></radialGradient></defs>
 <rect width="{w}" height="{h}" fill="url(#bg)"/><ellipse cx="{w*.77}" cy="{h*.55}" rx="{w*.5}" ry="{h*.85}" fill="url(#halo)"/>
 <g stroke="#3c8aaf" stroke-opacity=".09" stroke-width="1">{grid}</g>
 <path d="M 90 145 H {w-90}" stroke="#70e8ff" stroke-opacity=".25" stroke-width="2"/>
 <g font-family="PingFang SC, Helvetica Neue, sans-serif"><text x="90" y="103" fill="#83edff" font-size="36" letter-spacing="8">AWAKENING / 觉醒</text>
 <text x="{w-310}" y="103" fill="#bb8bff" font-size="25" letter-spacing="5">SYSTEM 0{idx}</text>
 '''+''.join(f'<text x="{tx}" y="{ty+n*spacing}" fill="#effaff" font-weight="600" font-size="{fs}">{esc(line)}</text>' for n,line in enumerate(lines))+f'''
 <rect x="{tx}" y="{sy-47}" width="70" height="5" fill="#7ae9ff"/>
 <text x="{tx}" y="{sy+14}" fill="#9eb7c9" font-size="{29 if device=='iphone' else 34}">{esc(subtitle)}</text>
 <rect x="{ix-12}" y="{iy-12}" width="{iw+24}" height="{ih+24}" rx="20" fill="#050c14" stroke="#80e4ff" stroke-opacity=".45" stroke-width="2"/>
 <image x="{ix}" y="{iy}" width="{iw}" height="{ih}" xlink:href="data:image/png;base64,{data}"/>
 <text x="90" y="{h-46}" fill="#8d9eaf" font-size="23">{esc(note)}</text></g></svg>'''
 folder=OUT/locale/device;folder.mkdir(parents=True,exist_ok=True)
 path=folder/f'{idx:02d}-{scene}.png';(folder/f'{idx:02d}-{scene}.svg').write_text(svg.replace('data:image/png;base64,'+data, '../../../raw/'+shot.name))
 png=cairosvg.svg2png(bytestring=svg.encode());import io
 Image.open(io.BytesIO(png)).convert('RGB').save(path)
 return dict(file=str(path.relative_to(OUT)),width=w,height=h,scene=scene,device=device,locale=locale,title=' / '.join(lines),source=str(shot.relative_to(ROOT)),source_type='native SwiftUI render, isolated sample fixture; no live purchase')
import sys
representative='--representative' in sys.argv
manifest=[]
for locale,rows in COPY.items():
 for device in ['iphone','ipad']:
  for i,(scene,lines,subtitle) in enumerate(rows,1):
   if representative and (locale!='zh-Hans' or i!=1):continue
   manifest.append(make(device,locale,i,scene,lines,subtitle))
(OUT/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
# Contact sheet: all decoded exports, no UI alteration.
thumbW,thumbH=640,520
sheet=Image.new('RGB',(thumbW*4,thumbH*((len(manifest)+3)//4)),(5,12,22));d=ImageDraw.Draw(sheet)
for i,m in enumerate(manifest):
 im=Image.open(OUT/m['file']);im.thumbnail((620,465));x=(i%4)*thumbW+(thumbW-im.width)//2;y=(i//4)*thumbH+30
 sheet.paste(im,(x,y));d.text(((i%4)*thumbW+15,(i//4)*thumbH+6),m['file'],fill=(150,224,241))
sheet.save(OUT/'contact-sheet.jpg',quality=90)
cards=''.join(f'<article><a href="{m["file"]}"><img src="{m["file"]}"></a><p>{esc(m["file"])} · {m["width"]} × {m["height"]}</p></article>' for m in manifest)
(OUT/'index.html').write_text('<!doctype html><meta charset="utf-8"><title>觉醒 · 横屏商店宣传图</title><style>body{background:#050c16;color:#def5ff;font:16px system-ui;margin:40px}main{display:grid;grid-template-columns:repeat(2,1fr);gap:32px}img{width:100%}p{color:#8fb6c8}</style><h1>觉醒 / AWAKENING</h1><p>真实 SwiftUI 样例档案；部分功能需 Pro。英文宣传文案对应简体中文应用界面。</p><main>'+cards+'</main>')
print(f'Exported {len(manifest)} images')
