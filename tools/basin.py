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

# Locations are composed at 8 units per chart pixel. Increase the distance
# between them, keeping the art at 1:1 and the chart at 256 x 176.
SCALE = 1.5
MAP_SCALE = 12
W, H = 256 * MAP_SCALE, 176 * MAP_SCALE


def world(x, y):
    return round(x * SCALE), round(y * SCALE)



# The north ridge has four approaches. Both roads to the southern shore
# descend below the valley. Use native pixels (center x/y, clear width).
STAIRS = [
    (616, 546, 76), (872, 636, 60), (1236, 720, 84), (2082, 568, 76),
    (1363, 1592, 56), (2018, 1524, 64),
]
TREADS, PITCH, LANDING = 8, 5, 10
SITES = [(960,734),(348,540),(1664,920),(1150,225)]
# Extra shrines are off the main paths. Broken spans can be vaulted.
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
    # Inland forks: a narrow upper causeway, the broken aqueduct, and a
    # meandering branch that joins the old road on the east shore.
    (48,[(557,592),(601,484),(568,383),(607,277)]),
    (53,[(1094,723),(1198,607),(1264,583),(1355,625),(1466,609),(1532,526)]),
    (40,[(608,484),(700,505),(783,543)]),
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
ISLANDS += [(581,406,61,60),(692,501,61,41),(1197,613,72,65),(1417,626,84,45)]
SITES = [world(*p) for p in SITES]
MEMORIES = [world(*p) for p in MEMORIES]
SPRINGS = [(world(*a),world(*b)) for a,b in SPRINGS]
ISLANDS = [(*world(x,y),*world(a,b)) for x,y,a,b in ISLANDS]
ROADS = [(round(w * 1.32), [world(*p) for p in path]) for w,path in ROADS]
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
    island(x,y,*world([248,237,250,222][i],[151,133,142,129][i]),.076)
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
    oval(ground,*world(x,y),*world(rx,ry),0)
# Keep a generous clear surface around the playable encounter ellipse.
for x,y in SITES:
    oval(ground,x,y,314,168,1)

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
    for i in range(580):
        x,y = rand(0,W),rand(0,H)
        col=R.choice([1,7,2,6,6])
        for j in range(rand(7,25)):
            x+=rand(-21,21)
            y+=rand(-4,6)
            rect(col,x,y,rand(30,120),rand(3,13))
    for i in range(14500):
        x,y = rand(0,W),rand(0,H)
        col=R.choice([7,7,7,2,8])
        rect(col,x,y,rand(4,39),1)
        if i%5==0:
            rect(9,x+7,y-2,rand(1,6),1)
    # Distant flooded buildings with vertical reflections.
    for _ in range(380):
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
            h = (45 if y<1125 else 28)+rand(6,21)+int(8*sin(x/17))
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
    for _ in range(12500):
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
                for k in range(-2,3):
                    u = round(x+nx*k*min(15,w*.115)+rand(-2,2))
                    v = round(y+ny*k*min(12,w*.115)+rand(-2,2))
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


def escarpment(edge, side, lip, base, walkable, rng):
    """Carry the ledge from a stair cheek to this bank's shoreline."""
    # Seat the ends two pixels into the coastal rim. Keep the collision face
    # straight so moving along the wall never catches on individual rocks.
    remaining = int(np.argmin(mask[lip, edge::side])) + 2
    walkable[lip:base, edge:edge+side*remaining:side] = False
    x = edge
    while remaining:
        # Project the same exposed basalt as on the outer cliffs. A broken
        # cap and hanging moss soften the join with the natural shore.
        width = rng.randint(5, 10)
        if remaining - width < 4:
            width = remaining
        remaining -= width
        left = min(x, x + side * (width - 1))
        a = lip - rng.randint(0, 4)
        rect(1, left, a, width, base-a)
        rect(2, left+1, a+2, width-1, base-a-rng.randint(3, 6))
        rect(rng.choice([3, 3, 12]), left+1, a+2, width//2, base-a-rng.randint(6, 12))
        rect(4, left+1, a+2, 1, rng.randint(4, 9))
        rect(4, left, a-2, width, 3)
        rect(5, left, a, width-1)
        rect(2, left, a+1, width)
        if width >= 5 and rng.randrange(3) == 0:
            rect(8, left+1, a-2, 3, rng.randint(6, 13))
            rect(9, left+1, a-3, 2, 5)
            rect(10, left+2, a-3, 2)
        x += side * width


def stairs(cx, cy, width, walkable):
    top = cy - TREADS * PITCH // 2
    foot = top + TREADS * PITCH
    left, right = cx - width//2, cx + width//2
    # Fail the build if a coastline change would truncate a tread, bury a
    # landing or leave a side wall over open water.
    if not (walkable[top-LANDING:foot+LANDING, left:right].all() and
            walkable[top:foot, left-7:right+7].all()):
        raise ValueError(f"Staircase at {(cx, cy)} needs a continuous approach")
    # End both curbs flush with the cliff face. The last two steps fan out
    # onto the lower path, leaving room to approach on a diagonal.
    lip, base = top + PITCH, foot - 2 * PITCH
    rng = random.Random(cx * H + cy)
    for edge, side in [(left-1, -1), (right, 1)]:
        escarpment(edge, side, lip, base, walkable, rng)

    # Short aprons of fitted stone let the winding road turn on level ground.
    for y in (top-LANDING, foot):
        for u in range(left, right, 16):
            size = min(16, right-u)
            rect(3, u, y, size, LANDING)
            rect(rng.choice([3, 4, 4, 13]), u+1, y+1, size-2, LANDING-2)
            rect(4, u+1, y+1, size-3)
        rect(4, left, y+LANDING-2, width, 2)
    for i in range(TREADS):
        y = top + i * PITCH
        extra = max(0, i - (TREADS - 3)) * 3
        rect(2, left-extra, y, width+2*extra, PITCH)
        rect(4, left-extra, y, width+2*extra, 3)
        rect(5, left-extra, y+2, width+2*extra)
        joint = cx + rand(-15, 14)
        rect(3, joint, y, 1, 3)
        rect(5, joint+1, y, rng.randint(2, 5))
        rect(3, left-extra, y, rng.randint(3, 8), 3)
        shade = rng.randint(3, 7)
        rect(3, right+extra-shade, y, shade, 3)
    rect(2, left, foot, width, 2)

    # Caps at the upper and lower ends of the retaining wall.
    for x in (left-7, right):
        rect(1, x, lip-2, 7, base-lip+4)
        for y in range(lip-2, base-PITCH, PITCH*2):
            rect(3, x+1, y, 5, PITCH*2-1)
            rect(4, x+1, y, 4, PITCH*2-3)
            rect(5, x+1, y, 1, PITCH*2-3)
        for y in (lip, base):
            rect(1, x-1, y-5, 9, 7)
            rect(3, x, y-3, 7, 4)
            rect(4, x-1, y-5, 9, 3)
            rect(5, x-1, y-5, 9)
            rect(14, x+1, y-4, 4)


def oval_arc(x,y,a,b,col,lo=0,hi=tau,width=1):
    pts=[(round(x+cos(t)*a),round(y+sin(t)*b)) for t in np.linspace(lo,hi,160)]
    line(col,*pts,width=width)


def court(i,x,y):
    # Each sacred site has different inlaid masonry. Keep the action area quiet.
    # A compass, an octagonal sun dial, a flooded bay, a quatrefoil garden.
    base = 7 if i==2 else 3
    trim = 8 if i==2 else 4
    if i==0:
        oval(d,x,y,307,164,2)
        oval(d,x,y,304,161,4)
        oval(d,x,y,298,157,3)
    elif i==1:
        for margin, col in [(0,2),(3,13),(5,12),(9,4),(11,2),(14,3)]:
            vs=[(x+u*(318-margin),y+v*(171-margin*.52))
                for u,v in [(-1,-.4),(-.45,-1),(.45,-1),(1,-.4),(1,.4),(.45,1),(-.45,1),(-1,.4)]]
            d.polygon(vs,col)
        for k in range(-280,281,12):
            rect(13,x+k,y+134-abs(k)//5,6,7)
            rect(4,x+k+1,y+134-abs(k)//5,4,2)
    elif i==2:
        for margin,col in [(0,2),(2,8),(4,9),(6,8),(10,7)]:
            vs=[]
            for j in range(150):
                a=tau*j/150
                b=8*sin(5*a)+7*sin(8*a)+4*sin(17*a)
                vs.append((x+(323+b-margin)*cos(a),y+(179+b*.45-margin*.63)*sin(a)))
            d.polygon(vs,col)
        for j in range(12):
            u,v=x-248+j*45,y-125+abs(j-6)*5
            oval(d,u,v,5,2,9)
            for k in range(7):
                rect(8,u+rand(-4,4),v+rand(1,26),rand(5,10))
    else:
        for margin,col in [(0,2),(2,5),(3,13),(7,12),(10,3)]:
            for side in [-1,1]:
                for vertical in [-1,1]:
                    oval(d,x+side*134,y+vertical*63,182-margin,114-margin//2,col)
            oval(d,x,y,293-margin,158-margin//2,col)
    # The boundary is part of the stonework, following the play area.
    for radius, col in [(1.03,2),(1.015,trim),(1,8 if i==2 else 4)]:
        oval_arc(x,y,268*radius,139*radius,col)
    for j in range(570):
        a=R.random()*tau
        u,v = cos(a),sin(a)
        q=sqrt(R.random())
        bx,by=round(x+u*264*q),round(y+v*136*q)
        rect(trim,bx,by,rand(1,6))
        if j%6==0:
            rect(2,bx+4,by+1,3)
    for j in range(72 if i in (0,1) else 0):
        a=j*tau/72
        u,v=cos(a),sin(a)
        b=round(x+u*300),round(y+v*157)
        line(2,(round(x+u*274),round(y+v*140)),b)
        if j%3==0:
            diamond(*b,5,3,2)
            diamond(*b,2,1,14)
        elif j%2==0:
            oval_arc(x,y,292,152,5,a,a+.095)
    if i in (0,1):
        oval_arc(x,y,286,149,2)
        oval_arc(x,y,278,144,trim)
    if i==0:
        for j in range(10):
            a=tau*j/10
            def point(angle,scale):
                return (x+cos(angle)*scale,y+sin(angle)*scale*.62)
            line(trim,(x,y),point(a-.21,99),point(a,193),point(a+.21,99),(x,y))
        for rad,col in [(131,2),(125,4),(77,2),(71,4),(47,2),(44,5)]:
            oval_arc(x,y,rad,round(rad*.64),col)
    elif i==1:
        for j in range(32):
            a=j*tau/32
            line(13,(round(x+cos(a)*154),round(y+sin(a)*79)),
                 (round(x+cos(a)*182),round(y+sin(a)*99)),width=6)
        oval_arc(x,y,154,79,2,width=2)
        oval_arc(x,y,159,85,4,width=2)
        for side in (-1,1):
            for k in range(3):
                oval_arc(x+162*side,y+10,25+k*17,15+k*11,trim)
        for j in range(8):
            a = tau*j/8
            b = round(x+cos(a)*216),round(y+sin(a)*113)
            line(2,(x,y),b)
            diamond(*b,7,5,trim)
        oval_arc(x,y,108,66,trim)
        oval_arc(x,y,103,62,trim)
    elif i==2:
        for j in range(35):
            a=rand(-165,165)
            oval_arc(x+a,y+rand(-85,79),rand(17,48),rand(4,11),8,0.2,2.7)
        for j in range(3):
            oval_arc(x,y,115+j*31,66+j*15,8)
    else:
        for k in range(8):
            a=k*tau/8
            def lotus(b,r):
                return (x+cos(b)*r,y+sin(b)*r*.56)
            line(4,lotus(a,52),lotus(a+.26,132),lotus(a,227),lotus(a-.26,132),lotus(a,52))
            diamond(*lotus(a,201),4,3,13)
        for dx,dy in [(-156,-57),(156,-57),(132,83),(-132,83)]:
            for k in range(6):
                oval_arc(x+dx+cos(k*tau/6)*13,y+dy+sin(k*tau/6)*9,11,7,trim)
            oval(d,x+dx,y+dy,14,9,2)
            oval_arc(x+dx,y+dy,19,13,5)
        for j in range(4):
            oval_arc(x,y,38+j*7,24+j*5,trim)
    for j in range(9):
        a=R.random()*tau
        bx,by=x+round(cos(a)*268),y+round(sin(a)*139)
        for k in range(rand(3,8)):
            q=(round(bx-cos(a)*6+rand(-4,4)),round(by-sin(a)*4+rand(-2,2)))
            line(2,(bx,by),q)
            bx,by=q


def foliage():
    edges = mask & (~np.roll(mask,-6,axis=0) | ~np.roll(mask,6,axis=0)
                  | ~np.roll(mask,7,axis=1) | ~np.roll(mask,-7,axis=1))
    ys,xs=np.nonzero(edges)
    for j in range(3450):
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


def contours(walkable):
    # Follow the coastline on pixel edges, then simplify it to short segments.
    # Inner loops are kept, so cutouts in the land stay impassable.
    border={}
    for dx,dy,ax,ay,bx,by in [(0,-1,0,0,1,0),(1,0,1,0,1,1),
                               (0,1,1,1,0,1),(-1,0,0,1,0,0)]:
        ys,xs=np.nonzero(walkable & ~np.roll(walkable,(-dy,-dx),(0,1)))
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
    walkable = mask.copy()
    for flight in STAIRS:
        stairs(*flight, walkable)
    for i,(x,y) in enumerate(SITES):
        court(i,x,y)
    foliage()
    contours(walkable)
    # The chart uses the same mask, with shadow and a raised coastline.
    # Indices 0..2 are water, indices 3..15 are land.
    publish(image.convert('RGB'),'basin','basin','terrain')
    chart=Image.new('RGB',(W//MAP_SCALE,H//MAP_SCALE),COLORS[1])
    m = np.array(Image.fromarray(walkable).resize(chart.size, Image.Resampling.NEAREST))
    def layer(region, col):
        chart.paste(COLORS[col], (0,0,*chart.size), Image.fromarray(region))
    layer(np.roll(m, 4, axis=0), 0)
    layer(np.roll(m, 2, axis=0), 2)
    layer(m, 3)
    layer(m & np.roll(m, 1, axis=0) & np.roll(m, 1, axis=1), 4)
    layer(m & ~np.roll(m, 1, axis=0), 5)
    layer(m & ~np.roll(m, -1, axis=0), 13)
    for x,y in SITES:
        yy,xx=np.indices(m.shape)
        r=((xx-x/MAP_SCALE)/19)**2+((yy-y/MAP_SCALE)/10)**2
        layer(m & (r<1.0) & (r>0.82), 3)
    publish(chart,'chart','basin','terrain')


if __name__ == '__main__':
    main()
