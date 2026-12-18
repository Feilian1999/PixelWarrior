"""The subterranean sanctuary and a continuous road through the mirror pools.

Use the native atlas for terrain (16x16 cells). The walkable edge of each
island and the collision outline come from the same ordered bank vertices.
"""
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw
from art_grid import palette, publish


class Stone:
    def __init__(self, height, origin_y):
        self.image = Image.new("P",(1024,height),1)
        self.image.putpalette([int(c[j:j+2],16) for c in palette("basin") for j in (1,3,5)])
        self.d = ImageDraw.Draw(self.image)
        self.y = origin_y
        self.rng = Random(73041+height)
        self.n = self.rng.randint

    def pt(self,x,y):
        return round(x)+512,round(y)+self.y

    def r(self,col,x,y,w=1,h=1):
        x,y=self.pt(x,y)
        self.d.rectangle((x,y,x+w-1,y+h-1),col)

    def p(self,col,points):
        self.d.polygon([self.pt(x,y) for x,y in points],col)

    def l(self,col,*points,width=1):
        self.d.line([self.pt(x,y) for x,y in points],col,width)

    def o(self,col,x,y,w,h,stroke=0):
        box=(*self.pt(x-w,y-h),*self.pt(x+w,y+h))
        if stroke:
            self.d.ellipse(box,outline=col,width=stroke)
        else:
            self.d.ellipse(box,col)

    def g(self,col,x,y,w,h):
        self.p(col,[(x-w,y),(x,y-h),(x+w,y),(x,y+h)])

    def lake(self):
        n=self.n
        lo=-self.y
        hi=self.image.height+lo
        self.r(6,-512,lo,1024,self.image.height)
        # Submerged towers and broken reflections, with open, dark water
        # between them. In grayscale it should read as silver over ink.
        for _ in range(self.image.height//2):
            x,y=n(-512,512),n(lo,hi)
            col=self.rng.choice([1,1,7,2])
            for i in range(n(2,6)):
                self.r(col,x+n(-40,40),y+i*3,n(19,100),n(1,6))
        for _ in range(self.image.height//5):
            x,y=n(-512,512),n(lo,hi)
            h,w=n(24,110),n(12,46)
            self.r(1,x,y-h,w,h)
            self.r(2,x,y-h,w//3,h-3)
            self.r(2,x-2,y-h-2,w+4,4)
            self.r(3,x-2,y-h-2,w+2)
            for j in range(8,w,6):
                self.r(7,x+j,y-h+8,2,h//2)
            for j in range(6):
                self.r(1,x+n(-9,9),y+j*3,w,2)
        for _ in range(self.image.height*2):
            x,y=n(-512,512),n(lo,hi)
            self.r(self.rng.choice([7,8,2,7]),x,y,n(3,33))
            if n(0,7)==0:
                self.r(9,x+n(3,12),y-1,n(1,3))

    def spire(self,x,y,h,w,lit=True):
        # Pilaster, chamfered capital, and inlaid lamp.
        for dy,dx,shade in [(8,6,1),(3,7,2),(-2,6,4),(-7,4,2)]:
            self.r(shade,x-w-dx,y+dy,2*(w+dx),5)
        for u,dx,c in [(-w,2*w,1),(1-w,w+2,2),(2-w,w//2,3),(w-4,2,2)]:
            self.r(c,x+u,y-h,dx,h-8)
        self.r(4,x-w+2,y-h,1,h//3)
        for dy,dx,shade in [(0,3,1),(-4,3,13),(-7,5,3),(-9,5,5)]:
            self.r(shade,x-w-dx,y-h+dy,2*(w+dx),3)
        self.p(2,[(x-w-5,y-h-9),(x,y-h-18),(x+w+4,y-h-9)])
        self.l(4,(x-w-5,y-h-9),(x,y-h-18),(x+2,y-h-16))
        self.g(0,x,y-h+9,6,12)
        self.g(14 if lit else 4,x,y-h+9,5,10)
        self.g(1,x,y-h+9,4,8)
        self.g(10 if lit else 8,x,y-h+9,2,6)
        self.r(8,x,y-h+24,1,max(1,h-40))
        for j in range(0,h-24,21):
            self.r(2,x-w,y-j-14,w//2,2)

    def ivy(self,x,y,extent=18):
        for _ in range(extent):
            dx,dy=self.n(-16,16),self.n(-5,5)
            h=self.n(4,15)
            self.r(7,x+dx,y+dy,2,h)
            self.r(8,x+dx,y+dy,1,h//2)
            self.r(8,x+dx,y+dy-2,self.n(2,6),3)
            self.r(9,x+dx+1,y+dy-3,self.n(1,4))
            if self.n(0,5)==0:
                self.g(10,x+dx+2,y+dy-4,1,2)

    def stelae(self, y, distance):
        for side in (-1,1):
            for i in range(4):
                x=(distance+i*54)*side
                height=self.n(35,94)
                self.spire(x,y+10*i,height,10+i%3*2,i%2==0)
                self.ivy(x,y-height-2+10*i,8)
                for j in range(4):
                    self.r(7,x+self.n(-12,4),y+10*i+15+3*j,self.n(12,25))

    def altar(self,x,y,w,h):
        # Eroded metal and slate, broken up with asymmetric strikes.
        for margin,c in [(0,1),(3,4),(5,12),(8,13),(10,2),(13,3)]:
            self.o(c,x,y,w-margin,h-margin)
        for i in range(60):
            a=tau*i/60
            dx,dy=cos(a),sin(a)
            k=5 if i%3==0 else 2
            self.l(2,(x+(w-3)*dx,y+(h-3)*dy),(x+(w-8-k)*dx,y+(h-8-k)*dy))
            if i%5==0:
                self.g(5,x+(w-6)*dx,y+(h-6)*dy,3,2)
        for i in range(w):
            a=tau*self.rng.random()
            t=self.rng.random()**.5
            u=x+(w-23)*t*cos(a)
            v=y+(h-18)*t*sin(a)
            self.r(4,u,v,self.n(2,7))
            self.r(2,u+3,v+1,self.n(1,3))


def sanctum():
    a=Stone(512,256)
    a.lake()
    # Above the threshold, ruined arches cross a field of waterfalls.
    for side in (-1,1):
        for i in range(4):
            u = side*(95+58*i)
            for j in range(8):
                a.r([7,8,9,8][j%4],u+j*2,-226,2,a.n(95,171))
            a.spire(u+side*18,-76+7*i,141,14,False)
        for j in range(3):
            x=side*(302+j*62)
            a.spire(x,50-j*15,242,18+(j%2)*8)
            a.ivy(x,-190-j*15)
        for arc,col in [(0,1),(3,3),(6,13),(10,1),(15,2)]:
            a.o(col,0,-48,245-arc,157-arc,3)
        for i in range(3):
            x=side*(134+i*30)
            for y in range(-252,-88+i*10,7):
                a.o(1,x,y,3,5)
                a.o(13,x,y,2,4,1)
                a.r(14,x-2,y-1,1,3)
            a.g(1,x,y+8,6,13)
            a.g(13,x,y+8,4,11)
            a.g(15,x,y+8,1,6)
    for dy,c in [(32,1),(21,2),(17,1),(13,4),(9,2),(4,13)]:
        a.o(c,0,dy,280,149)
    for x in range(-273,274,9):
        y=round(149*(1-(x/280)**2)**.5)
        a.r(1,x,y,6,29)
        a.r(3,x+1,y,3,24)
        a.r(4,x+1,y,1,13)
        a.r(8,x-1,y+32,9,2)
        if x%3==0 and a.n(0,8)==0:
            a.ivy(x,y+9,7)
    a.altar(0,0,282,152)
    for radius,col in [(1,4),(.97,2),(.95,4),(.71,2),(.70,4)]:
        a.o(col,0,0,268*radius,139*radius,1)
    # Two great, interlocking celestial orbits in the floor.
    for side in (-1,1):
        cx=side*65
        for radius,col in [(89,2),(87,4),(78,4),(52,2)]:
            a.o(col,cx,0,radius*1.35,radius,1)
        for i in range(18):
            angle=i*tau/18
            a.g(4,cx+110*cos(angle),82*sin(angle),3,2)
    for i in range(18):
        angle=i*tau/18+a.rng.uniform(-.10,.10)
        x,y=266*cos(angle),138*sin(angle)
        for j in range(a.n(4,11)):
            u,v=x-cos(angle)*a.n(3,9)+a.n(-4,4),y-sin(angle)*a.n(2,6)+a.n(-3,3)
            a.l(2,(x,y),(u,v))
            if j==3:
                a.l(2,(u,v),(u-6,v-4),(u-9,v-2))
            x,y=u,v
    # The empty throne receives the articulated head.
    for w,c in [(100,1),(97,4),(94,12),(88,13),(86,2),(80,1),(72,3),(70,2)]:
        a.o(c,0,-84,w,w)
    for i in range(48):
        q=i*tau/48
        a.l(1,(90*cos(q),-84+90*sin(q)),(98*cos(q),-84+98*sin(q)),width=3)
        if i%4==0:
            a.g(14,91*cos(q),-84+91*sin(q),3,5)
    for side in (-1,1):
        for j in range(2):
            x=side*(252+j*39)
            y=117-j*43
            a.spire(x,y,55,10)
            a.ivy(x,y+4)
        for i in range(14):
            x=side*(272+i*8)
            a.ivy(x,98+a.n(-14,20)+i*2,7)
    publish(a.image.convert("RGB"),'sanctum','basin','terrain')


def mirrors():
    a=Stone(1216,0)
    a.lake()
    for y in [130,336,504,742,883,1088]:
        a.stelae(y,232 if y not in (336,130) else 161)
    # One continuous walkable outline, mirrored around the processional way.
    bank=[(66,68),(88,92),(88,126),(52,153),(52,289),
          (101,309),(119,340),(119,389),(90,417),(52,427),(52,477)]
    for mid in (604,922):
        bank += [(150,mid-127),(198,mid-92),(198,mid+92),
                 (150,mid+127),(52,mid+127)]
        if mid==604:
            bank.append((52,795))
    outline=bank+[(-x,y) for x,y in reversed(bank)]
    segments=[coord for first,second in zip(outline,outline[1:]+outline[:1]) for pt in (first,second) for coord in pt]
    mesh='[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\n'
    mesh+='segments = PackedVector2Array('+', '.join(map(str,segments))+')\n'
    Path('assets/terrain/mirror_banks.tres').write_text(mesh)
    for offset,down,c in [(7,39,1),(6,26,2),(6,15,1),(5,6,4),(5,0,2),(3,0,5),(1,0,2),(0,0,3)]:
        a.p(c,[(x+(offset if x>0 else -offset),y+down) for x,y in outline])
    # Fitted bridge aprons. Travel between basins, with no floor markings.
    for top,foot in [(145,294),(430,476),(735,794)]:
        for y in range(top,foot,8):
            a.r(2,-48,y,96)
            a.r(4,-48,y+1,96)
            a.r(4,-48,y+2,a.n(10,59))
            a.r(2,a.n(-32,32),y,1,7)
        for side in (-1,1):
            for y in range(top,foot,21):
                x=48*side
                a.r(1,x-3,y,7,19)
                a.r(4,x-3,y,6,16)
                a.r(3,x-1,y,4,16)
                a.r(5,x-3,y,6,2)
    for middle in (604,922):
        # The first pool is calm. Roots and recessed carvings distinguish the
        # second, where the bronze locks are repeated at a human scale.
        for side in (-1,1):
            a.spire(side*174,middle-91,92,11)
            a.ivy(side*171,middle-91,8)
            for j in range(5):
                x=side*(76+j*18)
                a.ivy(x,middle+129,6)
                if j<3:
                    a.r(7,x,middle+130,5,26)
                    a.r(9,x,middle+130,1,23)
            for j in range(6):
                x=side*(192+a.n(-2,5))
                y=middle-90+j*33
                a.ivy(x,y,6)
                a.r(2,x-5,y+9,10,a.n(7,15))
            a.spire(side*169,middle+101,44,10,False)
        a.altar(0,middle,166,110)
        for margin,color in [(0,4),(2,2),(5,8),(7,7)]:
            a.o(color,0,middle,143-margin,87-margin)
        for j in range(148):
            q=a.rng.random()**.5
            theta=tau*a.rng.random()
            x=round(118*q*cos(theta))
            y=round(75*q*sin(theta))+middle
            a.r(a.rng.choice([2,6,8,8]),x,y,a.n(3,20))
        for side in (-1,1):
            cx=side*(83 if middle==922 else 90)
            cy=middle+(-8 if middle==922 else 10)
            for r,c in [(42,8),(41,7),(39,3),(36,2),(33,4),(31,2)]:
                a.o(c,cx,cy,r,r*.62)
            if middle==604:
                for i in range(7):
                    x=side*(67+8*i)
                    y=middle-91
                    a.l(2,(x,y),(x+side*12,y+50),(x,y+91),width=5)
                    a.l(4,(x,y),(x+side*12,y+50),(x,y+91))
            else:
                for i in range(12):
                    theta=i*tau/12
                    a.g(5,cx+37*cos(theta),cy+23*sin(theta),2,2)
        for j in range(10):
            x=a.n(-21,21)
            a.r(8,x,middle+a.n(-40,43),a.n(1,3))
    a.altar(0,360,103,60)
    for radius,c in [(69,2),(64,9),(62,7),(42,8),(41,7),(28,2),(24,4),(22,1)]:
        a.o(c,0,360,radius,radius*.65)
    for i in range(14):
        theta=tau*i/14
        a.g(10,52*cos(theta),360+34*sin(theta),3,2)
    for side in (-1,1):
        for y in (449,772):
            a.spire(side*58,y,69,10)
            a.ivy(side*62,y+1,7)
        a.spire(side*55,116,71,9)
        a.spire(side*100,375,63,9)
        a.ivy(side*100,392,9)
    for y in (267,183):
        a.o(2,0,y,52,18)
        a.o(1,0,y,49,15)
    a.o(2,0,101,39,22)
    a.o(5,0,101,34,19,1)
    a.o(1,0,101,30,16)
    for i in range(14):
        theta=tau*i/14
        a.g(15,34*cos(theta),101+19*sin(theta),2,1)
    publish(a.image.convert("RGB"),'mirrors','basin','terrain')


if __name__ == '__main__':
    sanctum()
    mirrors()
