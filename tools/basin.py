"""Author the valley, the chart and the collision shoreline from one silhouette.

Each brush below works on the native pixel grid. The background is a contiguous
16x16 atlas, so curved ridges can cross cell borders without repeating tiles.
Run with tools/.venv/bin/python tools/basin.py.
"""
import random
from math import sin, cos, pi, tau, hypot, atan2, sqrt
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from art_grid import palette, publish

W,H = 2048,1408
SITES = [(960,734),(348,540),(1664,920),(1150,225)]
# Extra shrines are off the main paths. The two broken spans can be vaulted.
MEMORIES = [(555,966),(1540,325),(1040,1174)]
SPRINGS = [((526,805),(530,895)), ((1396,306),(1468,319)), ((1333,1060),(1267,1123))]
# Control points are the center of the road, not a corridor grid.
ROADS = [
    (80,[(854,711),(738,683),(650,597),(557,592),(425,589)]),
    (98,[(816,646),(788,564),(834,470),(896,413),(922,329),(1010,266),(1082,250)]),
    (106,[(1039,779),(1162,792),(1252,872),(1326,909),(1392,908),(1479,870),(1620,900)]),
    (60,[(381,448),(438,321),(552,259),(638,239),(705,298),(768,366),(886,400)]),
    (68,[(1311,239),(1395,267),(1388,382),(1429,486),(1576,536),(1703,638),(1736,789),(1682,854)]),
    (61,[(259,617),(288,707),(390,769),(454,752),(502,768),(526,805)]),
    (54,[(999,840),(954,893),(888,963),(903,1057),(988,1126),(1040,1174)]),
    (55,[(1084,1168),(1164,1155),(1267,1123)]),
    (63,[(1333,1060),(1346,1010),(1380,967),(1398,900)]),
]
# Small side paths, lagoons and ruins. Widths are intentionally nonuniform.
ISLANDS = [
    (768,662,112,71),(649,597,68,48),(564,591,52,42),(413,332,90,66),
    (612,256,105,59),(850,422,122,67),(912,333,57,81),(785,566,67,62),
    (1231,845,87,66),(1373,906,91,76),(1390,349,53,89),
    (1540,325,87,52),(1430,483,86,60),(1685,622,110,73),(1720,735,59,74),
    (389,760,86,52),(555,966,104,84),(933,971,81,84),(1051,1167,129,62),
    (1143,1138,65,38),(1340,1030,47,42),(1055,832,131,67),(925,865,97,52),
]
R = random.Random(14319)
rand = R.randint
land = Image.new('1',(W,H),0)
ground = ImageDraw.Draw(land)


def oval(d,x,y,rx,ry,color):
    d.ellipse((round(x-rx),round(y-ry),round(x+rx),round(y+ry)),color)


def chain(points, interval=3):
    """Centripetal-looking roads with tangent-continuous Catmull-Rom spans."""
    knots = [points[0]]+points+[points[-1]]
    result = []
    for a,b,c,d in zip(knots,knots[1:],knots[2:],knots[3:]):
        count = max(2,round(hypot(b[0]-c[0],b[1]-c[1])/interval))
        for i in range(count):
            t = i/count
            result.append(tuple(round(y+0.5*t*((z-x)+t*((2*x-5*y+4*z-w)+t*(3*y-x-3*z+w))))
                                for x,y,z,w in zip(a,b,c,d)))
    return result+[points[-1]]


def island(x,y,rx,ry,rough=0.06):
    points=[]
    phase = R.random()*tau
    for i in range(90):
        a = i*tau/90
        k = 1+rough*(.5*cos(3*a+phase)+.7*sin(5*a-phase)+.32*cos(11*a)+R.uniform(-.28,.28))
        points.append((round(x+cos(a)*rx*k),round(y+sin(a)*ry*k)))
    ground.polygon(points,1)


for i,(x,y) in enumerate(SITES):
    island(x,y,[248,237,250,222][i],[151,133,142,129][i],.076)
for x,y,u,v in ISLANDS:
    island(x,y,u,v,.13)
for w,road in ROADS:
    for j,(x,y) in enumerate(chain(road)):
        radius = w/2*(1+.10*sin(j*.19)+.03*cos(j*1.6))
        oval(ground,x,y,radius,radius*.91,1)
for a,b in SPRINGS:
    for x,y in [a,b]:
        oval(ground,x,y,24,24,1)
# Inlets cut into the paths to give each fork a distinct silhouette.
for x,y,rx,ry in [(930,981,29,45),(749,418,25,28),(1659,592,34,20),(742,645,15,12)]:
    oval(ground,x,y,rx,ry,0)
# Keep a generous clear surface around the playable encounter ellipse.
for x,y in SITES:
    oval(ground,x,y,208,112,1)

mask = np.array(land)
COLORS = palette('basin')
image = Image.new('P',(W,H),6)
image.putpalette([int(k[i:i+2],16) for k in COLORS for i in (1,3,5)])
d = ImageDraw.Draw(image)


def rect(col,x,y,w=1,h=1):
    x,y = round(x),round(y)
    d.rectangle((x,y,x+w-1,y+h-1),col)


def line(col,*points,width=1):
    d.line(points,col,width)


def diamond(x,y,w,h,col):
    d.polygon([(x-w,y),(x,y-h),(x+w,y),(x,y+h)],col)


def background():
    # Pools of ink, shoals and long wind ripples.
    for i in range(270):
        x,y = rand(0,W),rand(0,H)
        col=R.choice([1,7,2,6,6])
        for j in range(rand(7,25)):
            x+=rand(-21,21)
            y+=rand(-4,6)
            rect(col,x,y,rand(30,120),rand(3,13))
    for i in range(7000):
        x,y = rand(0,W),rand(0,H)
        col=R.choice([7,7,7,2,8])
        rect(col,x,y,rand(4,39),1)
        if i%5==0:
            rect(9,x+7,y-2,rand(1,6),1)
    # Distant flooded buildings with vertical reflections.
    for _ in range(185):
        x,y = rand(0,W),rand(0,H)
        w,h = rand(12,42),rand(15,92)
        rect(1,x,y,w,h)
        rect(2,x+2,y+2,w//3,h-2)
        rect(3,x-1,y,w+2,3)
        rect(2,x+3,y-3,w-6,3)
        for j in range(4,w-2,5):
            rect(6,x+j,y+8,2,h//2)
        for j in range(7):
            rect(R.choice([1,7,8]),x+rand(-6,5),y+h+j*3,w,rand(1,3))


def cliffs():
    """Vertical organ-pipe rock with notched tops, minerals and wave foam."""
    south = mask & ~np.roll(mask,-1,axis=0)
    north = mask & ~np.roll(mask,1,axis=0)
    for dy in [80,73,64,48,34,18]:
        image.paste(1 if dy<=64 else (7 if dy==80 else 8),(0,dy,W,H+dy),land)
    for x in range(0,W,3):
        for y in np.flatnonzero(south[:,x]).tolist():
            h = (45 if y<750 else 28)+rand(6,21)+int(8*sin(x/17))
            w = rand(4,16)
            rect(1,x,y,w,h+7)
            rect(2,x+1,y,w-2,h)
            rect(R.choice([3,3,2,12]),x+1,y,w//2,h-rand(3,13))
            rect(4,x+1,y,1,rand(5,14))
            rect(2,x+2,y+12,2,rand(3,12))
            if x%12==0:
                rect(7,x-4,y+h+7,w+8,2)
                rect(9,x,y+h+9,rand(2,8))
            if x%27==0:
                rect(8,x+2,y+h//2,1,h//3)
    for x in range(0,W,5):
        for y in np.flatnonzero(north[:,x]).tolist():
            rect(8,x,y-4,5,5)
            rect(9,x,y-3,rand(1,4))


def terrain():
    surface = Image.new('P',(W,H),3)
    surface.putpalette(image.getpalette())
    s=ImageDraw.Draw(surface)
    for _ in range(6000):
        x,y=rand(0,W-1),rand(0,H-1)
        if not mask[y,x]:
            continue
        col = R.choice([4,4,3,3,3,12,7])
        for i in range(10):
            x+=rand(-9,9)
            y+=rand(-3,4)
            a,b=rand(2,16),rand(1,5)
            s.rectangle((x,y,x+a,y+b),col)
    image.paste(surface, (0,0), land)
    # Staggered, stepped rim.
    buf = np.array(image)
    for dy,dx,col in [(0,8,2),(0,-5,2),(5,0,2),(-6,0,2),(0,3,4),(0,-2,5),
                      (2,0,5),(-3,0,5),(-1,0,2)]:
        edge = mask & ~np.roll(mask,(dy,dx),(0,1))
        buf[edge]=col
    image.paste(Image.fromarray(buf).convert('P'))


def stone(x,y,w,h,col):
    d.polygon([(x-w,y),(x-w+3,y-h),(x+w-3,y-h),(x+w,y-1),(x+w-2,y+h),(x-w+2,y+h)],col)
    rect(5,x-w+3,y-h,rand(2,w))


def roads():
    for w,road in ROADS:
        last=(0,0)
        for j,(x,y) in enumerate(chain(road)):
            if not mask[y,x]:
                continue
            oval(d,x,y,int(w*.31),int(w*.26),3)
        for j,(x,y) in enumerate(chain(road,6)):
            if not mask[y,x]:
                continue
            angle=atan2(y-last[1],x-last[0])
            nx,ny = sin(angle),-cos(angle)
            last=(x,y)
            if j%2==0:
                for k in range(-1,2):
                    u = round(x+nx*k*15+rand(-2,2))
                    v = round(y+ny*k*12+rand(-2,2))
                    if rand(0,10)<8 and mask[v,u]:
                        stone(u,v,rand(6,12),rand(3,5),R.choice([3,4,4,4,13]))
            for k in [-1,1]:
                u,v = round(x+nx*w*.29*k),round(y+ny*w*.29*k)
                if mask[v,u]:
                    rect(5,u,v,rand(2,5))
                    rect(2,u+4,v+1,3)
                    if j%11==2:
                        diamond(u,v,4,3,2)
                        diamond(u,v,2,1,15)
    # Curved stair flights.
    for x,y,w,count,direction in [(863,418,52,8,3),(919,325,47,7,2),
                                    (432,308,45,9,2),(1716,697,43,11,-1),
                                    (1346,962,42,9,-1),(904,1038,38,7,1)]:
        for j in range(count):
            x-=direction
            y+=6
            if not mask[y,x-w//2] or not mask[y,x+w//2]:
                continue
            rect(2,x-w//2,y,w,6)
            rect(4,x-w//2,y,w,4)
            rect(5,x-w//2,y+3,w)
            rect(3,x+rand(-15,14),y,4,3)
            for side in (-1,1):
                rect(2,x+w//2*side-2,y-1,4,6)
                rect(5,x+w//2*side-2,y-3,4,2)


def oval_arc(x,y,a,b,col,lo=0,hi=tau,width=1):
    pts=[(round(x+cos(t)*a),round(y+sin(t)*b)) for t in np.linspace(lo,hi,160)]
    line(col,*pts,width=width)


def court(i,x,y):
    # Each sacred site has different inlaid masonry. Keep the action area quiet.
    # A compass, an octagonal sun dial, a flooded bay, a quatrefoil garden.
    base = 7 if i==2 else 3
    trim = 8 if i==2 else 4
    if i==0:
        oval(d,x,y,205,109,2)
        oval(d,x,y,203,107,4)
        oval(d,x,y,198,104,3)
    elif i==1:
        for margin, col in [(0,2),(3,13),(5,12),(9,4),(11,2),(14,3)]:
            vs=[(x+u*(215-margin),y+v*(116-margin*.52))
                for u,v in [(-1,-.4),(-.45,-1),(.45,-1),(1,-.4),(1,.4),(.45,1),(-.45,1),(-1,.4)]]
            d.polygon(vs,col)
        for k in range(-190,191,12):
            rect(13,x+k,y+85-abs(k)//5,6,7)
            rect(4,x+k+1,y+85-abs(k)//5,4,2)
    elif i==2:
        for margin,col in [(0,2),(2,8),(4,9),(6,8),(10,7)]:
            vs=[]
            for j in range(150):
                a=tau*j/150
                b=8*sin(5*a)+7*sin(8*a)+4*sin(17*a)
                vs.append((x+(217+b-margin)*cos(a),y+(121+b*.45-margin*.63)*sin(a)))
            d.polygon(vs,col)
        for j in range(12):
            u,v=x-174+j*30,y-84+abs(j-6)*3
            oval(d,u,v,5,2,9)
            for k in range(7):
                rect(8,u+rand(-4,4),v+rand(1,26),rand(5,10))
    else:
        for margin,col in [(0,2),(2,5),(3,13),(7,12),(10,3)]:
            for side in [-1,1]:
                for vertical in [-1,1]:
                    oval(d,x+side*89,y+vertical*42,122-margin,76-margin//2,col)
            oval(d,x,y,196-margin,105-margin//2,col)
    for j in range(280):
        a=R.random()*tau
        u,v = cos(a),sin(a)
        q=sqrt(R.random())
        bx,by=round(x+u*188*q),round(y+v*94*q)
        rect(trim,bx,by,rand(1,6))
        if j%6==0:
            rect(2,bx+4,by+1,3)
    for j in range(48 if i in (0,1) else 0):
        a=j*tau/48
        u,v=cos(a),sin(a)
        b=round(x+u*200),round(y+v*106)
        line(2,(round(x+u*180),round(y+v*95)),b)
        if j%3==0:
            diamond(*b,5,3,2)
            diamond(*b,2,1,14)
        elif j%2==0:
            oval_arc(x,y,195,102,5,a,a+.095)
    if i in (0,1):
        oval_arc(x,y,189,99,2)
        oval_arc(x,y,185,96,trim)
    if i==0:
        for j in range(10):
            a=tau*j/10
            def point(angle,scale):
                return (x+cos(angle)*scale,y+sin(angle)*scale*.62)
            line(trim,(x,y),point(a-.21,69),point(a,132),point(a+.21,69),(x,y))
        for rad,col in [(84,2),(81,4),(50,2),(46,4),(33,2),(29,5)]:
            oval_arc(x,y,rad,round(rad*.64),col)
    elif i==1:
        for j in range(32):
            a=j*tau/32
            line(13,(round(x+cos(a)*102),round(y+sin(a)*56)),
                 (round(x+cos(a)*122),round(y+sin(a)*66)),width=6)
        oval_arc(x,y,102,56,2,width=2)
        oval_arc(x,y,107,59,4,width=2)
        for side in (-1,1):
            for k in range(3):
                oval_arc(x+114*side,y+7,25+k*17,15+k*11,trim)
        for j in range(8):
            a = tau*j/8
            b = round(x+cos(a)*145),round(y+sin(a)*76)
            line(2,(x,y),b)
            diamond(*b,7,5,trim)
        oval_arc(x,y,72,44,trim)
        oval_arc(x,y,69,41,trim)
    elif i==2:
        for j in range(35):
            a=rand(-72,72)
            oval_arc(x+a,y+rand(-54,52),rand(17,48),rand(4,11),8,0.2,2.7)
        for j in range(3):
            oval_arc(x,y,90+j*19,55+j*9,8)
    else:
        for k in range(8):
            a=k*tau/8
            def lotus(b,r):
                return (x+cos(b)*r,y+sin(b)*r*.56)
            line(4,lotus(a,43),lotus(a+.26,90),lotus(a,157),lotus(a-.26,90),lotus(a,43))
            diamond(*lotus(a,135),4,3,13)
        for dx,dy in [(-108,-37),(108,-37),(89,58),(-89,58)]:
            for k in range(6):
                oval_arc(x+dx+cos(k*tau/6)*13,y+dy+sin(k*tau/6)*9,11,7,trim)
            oval(d,x+dx,y+dy,14,9,2)
            oval_arc(x+dx,y+dy,19,13,5)
        for j in range(4):
            oval_arc(x,y,38+j*7,24+j*5,trim)
    for j in range(9):
        a=R.random()*tau
        bx,by=x+round(cos(a)*181),y+round(sin(a)*94)
        for k in range(rand(3,8)):
            q=(round(bx-cos(a)*6+rand(-4,4)),round(by-sin(a)*4+rand(-2,2)))
            line(2,(bx,by),q)
            bx,by=q


def foliage():
    edges = mask & (~np.roll(mask,-6,axis=0) | ~np.roll(mask,6,axis=0)
                  | ~np.roll(mask,7,axis=1) | ~np.roll(mask,-7,axis=1))
    ys,xs=np.nonzero(edges)
    for j in range(2100):
        i=R.randrange(len(xs))
        x,y = int(xs[i]),int(ys[i])
        if j%3:
            for k in range(rand(5,14)):
                a,b=x+rand(-9,9),y+rand(-4,4)
                if mask[b,a]:
                    rect(2,a,b,rand(3,7),2)
                    rect(R.choice([4,5,8,8]),a,b-2,rand(1,5),2)
                    if k%4==0:
                        rect(10,a+1,b-3,2)
                    if k%7==0:
                        line(9,(a,b-3),(a+2,b-6))
        if j%13==0 and not mask[y+7,x]:
            for k in range(5):
                a=x+rand(-7,7)
                h=rand(5,25)
                rect(7,a,y,2,h)
                rect(8,a,y,1,h-1)
                rect(9,a,y,1,h//3)
    for x,y in [*MEMORIES,*(pt for pair in SPRINGS for pt in pair)]:
        for u,v,col in [(21,14,2),(19,12,5),(18,11,3),(13,8,2),(11,6,4)]:
            oval(d,x,y,u,v,col)
        diamond(x,y,8,5,15)


def contours():
    # Follow the coastline on pixel edges, then simplify it to short segments.
    # Inner loops are kept, so cutouts in the land stay impassable.
    border={}
    for dx,dy,ax,ay,bx,by in [(0,-1,0,0,1,0),(1,0,1,0,1,1),
                               (0,1,1,1,0,1),(-1,0,0,1,0,0)]:
        ys,xs=np.nonzero(mask & ~np.roll(mask,(-dy,-dx),(0,1)))
        for x,y in zip(xs.tolist(),ys.tolist()):
            border.setdefault((x+ax,y+ay),[]).append((x+bx,y+by))
    def simplify(pts):
        x,y=pts[0]
        dx,dy=pts[-1][0]-x,pts[-1][1]-y
        dist=[abs((u-x)*dy-(v-y)*dx) for u,v in pts]
        m=max(dist)
        if m <= 1.85*hypot(dx,dy):
            return [pts[0],pts[-1]]
        i=dist.index(m)
        return simplify(pts[:i+1])[:-1]+simplify(pts[i:])
    segments=[]
    while border:
        a=next(iter(border))
        path=[a]
        while True:
            now=path[-1]
            path.append(border[now].pop())
            if not border[now]:
                del border[now]
            if path[-1]==a:
                break
        if len(path)<24:
            continue
        mid=len(path)//2
        simple=simplify(path[:mid+1])[:-1]+simplify(path[mid:])
        for a,b in zip(simple,simple[1:]):
            segments.extend([*a,*b])
    data='[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\n'
    data+='segments = PackedVector2Array('+', '.join(map(str,segments))+')\n'
    Path('assets/terrain/coast.tres').write_text(data)
    print(len(segments)//4,'shoreline segments')


def main():
    background()
    cliffs()
    terrain()
    roads()
    for i,(x,y) in enumerate(SITES):
        court(i,x,y)
    foliage()
    contours()
    # Index source is generated with the basin palette. Full bleed keeps the
    # canvas aligned. Topology for the chart uses the same mask at 1:8 scale.
    publish(image.convert('RGB'),'basin','basin','terrain')
    chart=Image.new('RGB',(W//8,H//8),COLORS[1])
    m = land.resize(chart.size,Image.Resampling.NEAREST)
    chart.paste(COLORS[4],(0,0,*chart.size),m)
    publish(chart,'chart','basin','terrain')


if __name__ == '__main__':
    main()
