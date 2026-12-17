"""Original 32px traveller poses. Rows face south, east and north."""
from PIL import Image, ImageDraw
from pathlib import Path
import subprocess, sys

palette = 'art/palettes/red_anger.hex'
colors = ['#' + c for c in Path(palette).read_text().split()]
frames = [(0,0,0,0), (0,1,0,0), (1,0,0,0), (0,0,0,0)]
frames += [(1,b,s,0) for b,s in [(1,3),(0,2),(0,0),(1,-3),(0,-2),(0,0)]]
for hand, count in [(1,6),(-1,6),(1,8)]:
    for i in range(count):
        strike = i in (2,3)
        frames.append((3 if strike else -1 if i<2 else 1, -1 if strike else 0,
                       2 if i>=2 else 0, hand * (-3 if i<2 else 4 if strike else 1)))
frames += [(4,-2,3,2),(4,-3,2,3),(3,-2,1,2),(2,-1,0,1),(-2,-1,1,-2)]
size = (len(frames)*32,96)
sheet = Image.new('RGB',size,'#ff00ff')
for row in range(3):
    for i,(lean,bob,stride,arm) in enumerate(frames):
        tile = Image.new('RGBA',(32,32))
        d = ImageDraw.Draw(tile)
        def box(x,y,w,h,c):
            d.rectangle((x,y,x+w-1,y+h-1),colors[c])
        for side in (-1,1):
            x = 14 + side*(stride if row==1 else 3)
            y = 23 - (2 if side*stride<0 else 0)
            box(x,y,4,6,1)
            box(x+1,y,2,3,3)
            box(x,y+4,5,2,2)
        x,y = 16+(lean if row==1 else 0),15-bob
        box(x-5,y,10,9,1)
        box(x-6,y+6,12,3,2)
        box(x-3,y+2,5,4,3)
        box(x-5,y+5,10,1,12)
        box(x-1,y+5,2,2,10)
        box(x-6-arm,y+2,3,5,2)
        box(x-6-arm,y+4,3,2,15)
        box(x+4+arm,y+1,3,5,3)
        box(x+4+arm,y+4,3,2,14)
        box(x-5,y-8,11,9,1)
        if row!=2:
            for eye in ([4] if row else [-2,3]):
                box(x+eye,y-4,1,2,15)
        box(x-6,y-11,12,6,4)
        box(x-4,y-13,8,5,5)
        box(x-7,y-10,5,3,5)
        box(x+2,y-11,5,4,5)
        box(x-6,y-7,2,5,4)
        box(x-1,y-6,2,3,4)
        box(x+5,y-7,2,2,4)
        if row==2:
            box(x-5,y-6,10,5,4)
            box(x-2,y+3,4,5,1)
            box(x-1,y+4,2,3,15)
        box(x-6,y-1,12,3,8)
        box(x-5,y-2,11,2,9)
        box(x-5,y-2,5,1,10)
        for px,py in [(0,1),(0,-1),(1,0),(-1,0)]:
            sheet.paste(colors[0],(32*i+px,32*row+py,32*i+px+32,32*row+py+32),tile)
        sheet.paste(tile,(32*i,32*row),tile)
# Registration pixels retain frame alignment and are clipped by the runtime region.
for p in [(0,0),(size[0]-1,95)]:
    sheet.putpixel(p,(13,11,16))
sheet.save('art/raw/weaver.png')
subprocess.run([sys.executable,'tools/pixelize.py','art/raw/weaver.png','--palette',palette,
                '--canvas','1120x96','--grid','1','--bg','ff00ff','--pad-bottom','0',
                '--out','art/processed/weaver.png','--index-out','assets/sprites/player/weaver_index.png'],check=True)
