"""The suspended bell keeper. Draw mirrored facets on a 64px grid."""
from pathlib import Path
from PIL import Image, ImageDraw
import subprocess, sys

palette = 'art/palettes/ruins.hex'
colors = ['#'+s for s in Path(palette).read_text().splitlines()]
tile = Image.new('RGBA',(64,64))
pen = ImageDraw.Draw(tile)


def pair(index, *points):
    for mirror in (False, True):
        pen.polygon([(63-x if mirror else x,y) for x,y in points],colors[index])


for i in (0, 1):
    pen.ellipse((9+i,3+i,54-i,48-i),outline=colors[0 if i==0 else 10])
pair(2,(31,18),(17,29),(12,55),(21,52),(31,61))
pair(8,(31,27),(19,36),(16,52),(27,46))
pair(9,(28,33),(26,45),(21,50))
pair(10,(31,44),(27,49),(31,58))
pair(7,(31,47),(30,50),(31,54))
pair(1,(31,13),(9,21),(17,37),(31,46))
pair(4,(31,22),(16,24),(21,34),(31,39))
pair(2,(31,23),(17,26),(31,37))
pair(15,(31,31),(28,35),(31,40))
pair(7,(31,33),(30,35),(31,37))
pair(1,(31,12),(18,9),(22,26),(31,32))
pair(5,(31,13),(20,4),(23,19),(31,24))
pair(7,(31,13),(21,6),(23,13))
pair(4,(31,3),(27,11),(31,18))
pair(10,(31,5),(30,10),(31,13))
pair(15,(31,24),(24,21),(26,24),(31,26))
pair(7,(30,24),(28,24),(30,25))
pair(1,(2,12),(16,21),(18,33),(6,30))
pair(4,(3,14),(15,21),(6,26))
pair(5,(3,14),(15,21),(12,21))
pair(10,(6,27),(15,24),(13,26))
pair(3,(6,34),(15,36),(11,48),(3,45))
pair(5,(6,34),(15,36),(6,37))
pair(1,(10,38),(15,36),(11,48),(8,47))
pair(15,(6,39),(8,41),(6,44),(5,42))
pair(2,(4,48),(10,50),(5,56))
raw = Image.new('RGB',(64,64),'#ff00ff')
for x,y in ((0,-1),(0,1),(-1,0),(1,0)):
    raw.paste(colors[0],(x,y,x+64,y+64),tile)
raw.paste(tile,(0,0),tile)
raw.save('art/raw/keeper.png')
subprocess.run([sys.executable,'tools/pixelize.py','art/raw/keeper.png','--palette',palette,
                '--canvas','64x64','--grid','1','--bg','ff00ff','--out','art/processed/keeper.png',
                '--index-out','assets/sprites/enemies/keeper_index.png'],check=True)
