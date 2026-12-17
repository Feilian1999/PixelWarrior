"""Pixel-grid drawing helpers for original game art. Run from the repository root."""
from pathlib import Path
from math import cos, sin, tau
import subprocess
import sys

from PIL import Image, ImageDraw

KEY = '#ff00ff'


def publish(source, name, theme, dest):
    raw = Path('art/raw') / (name + '.png')
    source.save(raw)
    subprocess.run([
        sys.executable, 'tools/pixelize.py', str(raw), '--palette', f'art/palettes/{theme}.hex',
        '--canvas', f'{source.width}x{source.height}', '--grid', '1', '--bg', 'ff00ff',
        '--pad-bottom', '0', '--out', f'art/processed/{name}.png',
        '--index-out', f'assets/{dest}/{name}_index.png',
    ], check=True)


def palette(name):
    return ['#' + s for s in Path(f'art/palettes/{name}.hex').read_text().splitlines()]


class Sheet:
    """Uniform frames. The runtime skips the 1px outer registration margin."""
    def __init__(self, name, theme, width, height, columns, rows=1):
        self.name, self.theme = name, theme
        self.colors = palette(theme)
        self.w, self.h = width, height
        self.columns = columns
        self.sheet = Image.new('RGB', (columns*width, rows*height), KEY)

    def frame(self, number, outline=True):
        self.index = number
        self.outline = outline
        self.tile = Image.new('RGBA', (self.w, self.h))
        self.d = ImageDraw.Draw(self.tile)
        self.mirror = False
        self.x = self.y = 0
        return self

    def place(self, x, y, mirror=False):
        self.x, self.y, self.mirror = x, y, mirror

    def point(self, x, y):
        x = round(x + self.x)
        return (self.w-1-x if self.mirror else x, round(y + self.y))

    def rect(self, color, x, y, w=1, h=1):
        a, b = self.point(x, y)
        self.d.rectangle((a-w+1 if self.mirror else a, b, a if self.mirror else a+w-1, b+h-1),
                         self.colors[color])

    def poly(self, color, *points):
        self.d.polygon([self.point(x,y) for x,y in points], self.colors[color])

    def line(self, color, *points, width=1):
        self.d.line([self.point(x,y) for x,y in points], self.colors[color], width)

    def oval(self, color, x, y, rx, ry, width=0):
        a,b = self.point(x,y)
        box = (a-rx,b-ry,a+rx,b+ry)
        if width:
            self.d.ellipse(box, outline=self.colors[color], width=width)
        else:
            self.d.ellipse(box, self.colors[color])

    def gem(self, color, x, y, w, h):
        self.poly(color, (x-w,y),(x,y-h),(x+w,y),(x,y+h))

    def ring(self, x, y, r, c, n=18):
        self.oval(c,x,y,r,r,1)
        for i in range(n):
            a = tau*i/n
            self.line(c,(x+cos(a)*(r-2),y+sin(a)*(r-2)),(x+cos(a)*r,y+sin(a)*r))

    def finish(self):
        x = self.w * (self.index % self.columns)
        y = self.h * (self.index // self.columns)
        if self.outline:
            for i,j in [(0,1),(1,0),(0,-1),(-1,0)]:
                self.sheet.paste(self.colors[0],(x+i,y+j,x+i+self.w,y+j+self.h),self.tile)
        self.sheet.paste(self.tile,(x,y),self.tile)

    def save(self, dest):
        for p in [(0,0),(self.sheet.width-1,self.sheet.height-1)]:
            self.sheet.putpixel(p, (13,11,16))
        publish(self.sheet,self.name,self.theme,dest)
