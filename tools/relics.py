"""Original 1:1 combat atlas. Run from project root with tools/.venv/bin/python.

One sheet per guardian. Cells are 64px, with a one-pixel registration gutter.
The upper row opens the heart, the second animates the guardian's instrument,
and the third carries travelling attacks. Game code only reads indexed sheets.
"""
from math import sin, cos, tau, pi
from random import Random

from art_grid import Sheet


def glint(c, x, y, size, col=5):
    c.line(col, (x-size, y), (x+size, y))
    c.line(col, (x, y-size-1), (x, y+size+1))
    if size > 2:
        c.gem(col, x, y, 2, 2)


def heart(c, f, hue):
    """Hinges split to expose porcelain fire, a bronze sun, a pearl or an iris."""
    gap = [0, 2, 5, 8, 10, 11, 10, 9][f]
    p, o, l, g = c.poly, c.oval, c.line, c.gem
    o(1, 32, 32, 10, 11)
    if f > 0:
        o(6, 32, 32, 9, 10)
        o(8, 32, 32, 8, 9)
        if hue == 'tide':
            o(10, 32, 32, 7, 7)
            o(11, 31, 31, 6, 5)
            o(5, 31, 31, 4, 4)
            o(10, 34, 35, 1, 1)
        elif hue == 'bronze':
            for size, col in ((8, 9), (7, 10), (6, 11), (5, 5)):
                o(col, 32, 32, size, size)
            for j in range(8):
                a = j * tau / 8
                g(5, 32 + cos(a)*7, 32 + sin(a)*7, 1, 1)
        elif hue == 'dream':
            p(11, (23,32), (29,26), (35,26), (41,32), (35,38), (29,38))
            g(5, 32, 32, 6, 9)
            g(15, 32, 32, 2, 6)
        else:
            for k in range(3):
                x = 28 + k*4
                g(5, x, 32, 3, 9 if k == 1 else 5)
            g(11, 32, 32, 2, 5)
    for flip in [False, True]:
        c.place(-gap, 0, flip)
        p(1, (31,16), (31,48), (23,43), (19,37), (19,27), (22,22))
        p(7, (31,18), (31,46), (23,40), (21,33), (25,25))
        l(10, (30,19), (24,23), (20,29), (20,32))
        l(14, (20,37), (26,44), (30,45))
        if hue == 'ember':
            p(8, (29,24), (20,22), (15,14), (16,28), (24,38), (28,38))
            p(10, (16,18), (19,23), (26,24), (24,27), (19,25))
            p(9, (15,32), (25,37), (24,42), (17,38))
            l(11, (16,16), (20,22), (26,23))
        elif hue == 'bronze':
            o(1, 24, 31, 7, 7)
            o(9, 24, 31, 6, 6)
            o(12, 24, 31, 4, 4)
            o(11, 24, 31, 2, 2)
            l(14, (19,37), (19,44), (23,48))
            g(15, 23, 48, 1, 3)
        elif hue == 'tide':
            p(8, (25,29), (15,21), (16,33), (26,42))
            p(9, (17,25), (17,32), (22,35), (24,33))
            l(11, (15,21), (17,29), (23,32))
            g(15, 21, 37, 1, 2)
            l(10, (18,39), (20,46), (24,49))
        else:
            p(8, (28,28), (18,19), (14,17), (16,31), (22,36), (18,39), (21,46), (29,38))
            p(9, (16,20), (24,26), (26,34), (18,30))
            p(7, (18,22), (22,26), (24,32), (19,30))
            l(10, (15,18), (17,29), (21,32))
            g(15, 21, 27, 1, 2)
            g(11, 23, 40, 2, 3)
        g(13, 29, 31, 3, 8)
        g(14, 30, 30, 1, 5)
        l(11 if gap else 4, (31,23), (31,40))
    c.place(0,0)
    if f >= 3:
        glint(c, 28, 28, [2,3,4,3,2][f-3])
        for j in range(4):
            a = (j+0.02*f) * pi/2
            d = 12 + (j*2+f) % 5
            g(11, 32 + cos(a)*d, 32 + sin(a)*d, 1, 1)
    else:
        g(1, 32, 32, 4, 8)
        g(9, 32, 32, 3, 6)
        g(11, 32, 31, 1, 4)


def bell(c, f):
    """Paired cast bells: hanging cords, split lip, clapper, fractured plinth."""
    p,l,o,r,g = c.poly, c.line, c.oval, c.rect, c.gem
    t = max(0, f-3)
    rng = Random(31)
    for size, col, height in ((25,1,7),(23,3,6),(21,4,5),(18,2,4)):
        o(col, 32, 54, size, height)
    l(14, (11,53), (16,56), (27,58))
    for flip in [False,True]:
        c.place(0,0,flip)
        # Pillars remain when the arch breaks.
        x = 12
        y = 12 if not t else 23 + t * 6
        r(1, x-3, y, 7, 54-y)
        r(3, x-2, y, 4, 54-y)
        r(7, x+1, y, 1, 54-y)
        r(9, x-2, y, 1, 54-y)
        r(1, 6, 48, 11, 7)
        r(8, 7, 49, 9, 2)
        r(11, 8, 49, 4, 1)
        if t == 0:
            r(8, 8, 23, 8, 2)
            r(14, 8, 44, 8, 2)
            l(13, (7,14), (7,30), (4,39))
            g(10, 7, 26, 2, 4)
            r(11, 7, 25)
            p(8, (7,31), (4,38), (8,38))
            # Upswept temple eaves and a braided support.
            p(1,(32,6),(18,10),(6,11),(3,7),(4,16),(13,21),(32,17))
            p(3,(32,7),(18,11),(6,12),(4,10),(7,15),(15,17),(32,14))
            l(14,(4,9),(8,13),(18,12),(27,9),(32,9))
            l(9,(11,17),(19,17),(31,14))
            l(13,(15,17),(21,21),(27,22),(32,18))
    c.place(0,0)
    if t:
        for i in range(17):
            x = rng.randint(12,52)
            y = rng.randint(48,56) - (rng.randint(12,37)*sin(pi*t/4) if i % 3 == 1 else 0)
            w = rng.randint(2,5)
            p(7, (x-w,y+1), (x-1,y-4), (x+w,y), (x+1,y+4))
            l(10 if t < 4 else 8, (x-w,y+1), (x-1,y-4), (x+2,y-1))
        if t > 1:
            return
    sway = [0,1,0,-1,0][f]
    c.place(sway, 3*t)
    g(7,32,10,7,8)
    g(10,32,9,5,6)
    g(15,32,9,2,4)
    r(9,30,15,5,11)
    p(1,(16,45),(20,34),(21,25),(25,20),(32,18),(39,20),(43,25),(44,34),(48,45))
    p(8,(18,44),(21,33),(22,25),(26,21),(32,20),(38,21),(42,26),(43,34),(46,44))
    p(9,(22,38),(24,25),(28,22),(35,22),(29,26),(27,40))
    p(7,(38,23),(42,29),(43,37),(46,43),(39,42))
    for y in (26,40):
        w = 11 if y == 26 else 14
        r(7,32-w,y-1,w*2+1,4)
        r(10,32-w,y,w*2+1,2)
        r(11,33-w,y,8)
    for x in (23,41):
        r(11, x, 30, 1, 6)
    g(6,32,33,7,6)
    g(10,32,33,5,5)
    g(12,32,33,3,4)
    g(15,32,33,1,2)
    o(1,32,45,16,4)
    o(10,32,44,16,3)
    o(7,32,45,13,2)
    o(9,32+sway*2,48,3,4)
    r(11,31+sway*2,47,2,2)
    if t:
        l(5,(32,20),(29,33),(36,36),(31,45),width=2)
        l(5,(18,40),(23,30),(31,32))
        l(11,(39,44),(35,29),(43,31))
    else:
        glint(c, 24, 25, 1 + (f % 3), 11)


def rubble(c, f):
    """Rock struck from the sun dial and a separate hoof-dust cycle."""
    dust = f >= 4
    t = f % 4
    for j in range(4):
        dx = (j-2)*6 + 2
        x = 32 + dx + (t-1)*(j-2)
        y = 32 + (j*7 % 5) - 4 - [0, 6, 4, 0][t]
        w = [4, 6, 5, 2][t] + j%2
        if dust:
            x -= t*3
            c.oval(3,x,y,w+2,w)
            c.oval(4,x+1,y-2,w,w-1)
            c.line(14,(x-w,y-2),(x-2,y-w),(x+1,y-w))
            c.rect(11,x+6,y-5,2)
        else:
            c.poly(7,(x-w,y),(x,y-w-3),(x+w,y),(x+2,y+w),(x-w,y+4))
            c.poly(3,(x-w,y),(x,y-w-3),(x+1,y+2),(x-w,y+4))
            c.line(10,(x-w,y),(x,y-w-3),(x+w,y))
            c.rect(11,x-1,y-w-3,2)
            c.rect(9,x-1,y+w+3,1,3)

def waterspout(c, f):
    """A whirlpool swells and erupts into a fan of spray."""
    p,l,o,r = c.poly,c.line,c.oval,c.rect
    rng = Random(45)
    # Base of the pool is (32,44). Broken spirals, with sea foam on the crests.
    o(6,32,45,26,12)
    for j in range(7):
        a = j*tau/7 + f*0.52
        radius = 26 - j % 3 * 6
        def wave(z,extra=0):
            return (32+cos(z)*(radius+extra),45+sin(z)*(radius+extra)*0.48)
        for col,delta,w in [(7,-4,6),(8,-2,4),(9,0,2),(10,1,1)]:
            l(col,*[wave(a+k*0.08,delta) for k in range(17)],width=w)
        if j%2 == 0:
            l(5,wave(a),wave(a+.15),wave(a+.22))
    if f < 4:
        o(7,32,42-f,9+f,4+f)
        o(8,32,42-f,7+f,3+f)
        o(10,32,42-f,6,2,1)
        for i in range(4+2*f):
            x,y = rng.randint(15,49),rng.randint(32-f*5,44)
            o(11,x,y,1,2)
            r(5,x,y-1)
        return
    t = f-4
    for j in range(7):
        x = 32 + (j-3)*6
        h = [20,40,34,16][t] - abs(j-3)*4 + rng.randint(-3,3)
        u = x + (j-3) * [1,2,3,3][t]
        v = 46-h
        p(8, (x-6,47),(x-3,v+11),(u-4,v+5),(u,v),(u+4,v+1),(x+5,46))
        p(9, (x-4,47),(x-2,v+7),(u-3,v+2),(u,v),(x+1,v+11),(x+3,45))
        p(10, (x,44),(x-1,v+6),(u-2,v+2),(u+2,v),(x+2,v+7))
        l(5,(x,v+10),(u-2,v+2),(u,v),(u+3,v+2),width=2)
        r(11,u+2,max(2,v-4),2,3)
        r(5,u-2,v+7,1,4)
        o(10,x,46+j%3,5,3)
        o(5,x-2,46+j%3,2,2)
    for j in range(14):
        r(11,rng.randint(4,60),rng.randint(8,53),rng.randint(1,2),rng.randint(1,4))


def breaker(c, f):
    """Right-moving water. The foam at x=32 is the contact plane."""
    p,l,o,r = c.poly,c.line,c.oval,c.rect
    if f >= 4:
        # The whale's countercurrent, a spiral with a pearl on its leading edge.
        t = (f-4)*pi*0.5
        for j in range(3):
            a = t + j*tau/3
            def hook(k,offset):
                rad = 28-k*.7 + offset
                return 32+cos(a+.14*k)*rad,32+sin(a+.14*k)*rad
            for col, offset, width in [(7,-3,6),(8,-1,4),(10,0,2),(5,2,1)]:
                l(col,*[hook(i,offset) for i in range(19)],width=width)
            o(11,*hook(13,3),2,2)
        o(8,32,32,10,10)
        o(10,32,32,8,8)
        o(5,30,31,6,6)
        glint(c,27,27,3)
        return
    # Ribbons with different wavelengths. Keep both ends tangent to a
    # vertical crest so any two of the four pieces can join, even diagonally.
    rng = Random(782+f)
    for y in range(1,63):
        t = (y-1)/61
        taper = sin(t*pi)
        a = t*tau
        bend = round((3.2*sin(1.4*a+1.5*f)+2.4*cos(3.21*a+f))*taper)
        x = 32 + bend
        w = int((7 + 4*cos(a*3+f) + 5*sin(a+f))*taper)
        u = x - 14 - w
        r(7, max(1,u-5), y, 15 + w)
        r(8, max(1,u-1), y, 12 + w)
        r(9, x-9-w//2, y, 10+w//2)
        froth = int(4 + taper*(3*sin(a*3.75+f) + 2*cos(a*7+f*2)))
        r(10,x-max(1, froth)-3,y,6+max(1,froth))
        r(11,x-1,y,3+round(sin(11*a)))
        if rng.random() > .21:
            r(5,x,y,2 + y%2)
        if rng.random() > .79:
            r(11,x+rng.randint(4,12),y,rng.randint(1,3))
        if y%3 == 0 and u>5:
            r(9,max(1,u-7),y,3)
    for j in range(3):
        x = 27 + rng.randint(-2,3)
        y = [11,31,50][j] + rng.randint(-3,3)
        k = rng.randint(3,7)
        side = 1 if (f+j)%3 else -1
        def curl(s,off):
            angle = s*.29
            d = k*(1-s/19) + off
            return (x - k + cos(angle)*d, y + side*sin(angle)*d)
        for col,off,width in ((8,1,4),(9,0,3),(10,0,2),(11,1,1)):
            l(col,*[curl(t,off) for t in range(18)],width=width)
        for z in range(7):
            u = rng.randint(26,35)
            v = rng.randint(y-4,y+5)
            if v >= 59:
                continue
            o(10,u,v,3,3)
            o(5 if z%2==0 else 11,u+1,v-1,2,2)
        r(5,x-k,y,2,2)


def lotus(c, f):
    """Slender petals fold inward between notes. Roots never move."""
    p,l,o,g = c.poly,c.line,c.oval,c.gem
    bloom = [0,1,2,3,4,5,3,1][f]
    lit = f in (3,4,5)
    solved, lost = f==6, f==7
    o(1,32,43,21,8)
    for flip in [False, True]:
        c.place(0,0,flip)
        p(6,(31,46),(14,45),(6,37),(18,37),(10,32),(23,33))
        p(7,(27,43),(12,39),(18,43))
        l(15 if solved else 3,(10,39),(17,44),(25,46))
        p(1,(31,47),(22,48),(14,54),(27,52))
        l(13,(19,51),(22,49),(30,48))
    c.place(0,0)
    for j in [4,5,3,6,2,7,1,0]:
        a = (j*2+1)*pi/8
        u,v = sin(a),cos(a)
        def pt(d,side=0):
            return 32 + d*u + v*side, 34 + d*v*.68 - u*side - d*(5-bloom)*.1
        k = 16 + 2*bloom - (j%2)*2
        outside = 13 if lost else (10 if lit else (9 if solved else 3))
        inside = 14 if lost else (11 if lit else (15 if solved else 4))
        p(1,pt(2),pt(k*.6,-6),pt(k+2),pt(k*.6,6))
        p(7 if not lost else 12,pt(3),pt(k*.58,-5),pt(k),pt(k*.58,5))
        p(outside,pt(4),pt(k*.6,-4),pt(k),pt(k*.7,1))
        l(inside,pt(k*.49,-3),pt(k),pt(k*.69,3))
        l(5 if lit else outside,pt(6),pt(k*.81))
    o(1,32,32,8,8)
    o(8 if not lost else 13,32,32,7,7)
    o(11 if lit else 2,32,32,6,6)
    g(5 if lit else (15 if solved else 14),32,31,4,6)
    if lit:
        for i in range(9):
            a = tau*i/9+f*.17
            x, y = 32+26*cos(a), 29+22*sin(a)
            glint(c,x,y,2 if i%3==0 else 1,5 if i%2 else 10)
        glint(c,32,29,5)
    if lost:
        for i in (0,1):
            l(11,(24,25+i),(39,39+i))


def silk(c, f):
    """Flying moths at the head of the silk, or scales gathering on the wings."""
    p,g,l = c.poly,c.gem,c.line
    if f >= 4:
        for j in range(12):
            a = tau*j/12 + f*.21
            r = 8 + ((7-f)*4+j*9) % 17
            x,y = 32 + cos(a)*r,32+sin(a)*r
            g(9 if j%2 else 11,x,y,1,2)
            if j%3==0:
                glint(c,x,y,2,10)
        g(7,32,32,6,10)
        g(10,32,32,4,7)
        g(5,32,32,2,5)
        return
    fold = [0,3,7,3][f]
    for flip in [False,True]:
        c.place(0,0,flip)
        x = 19+fold
        p(7,(32,33),(x,17),(x+1,29),(x+4,33),(x+2,40),(x+5,43),(32,38))
        p(9,(31,33),(x+1,20),(x+2,28),(x+6,32),(31,38))
        p(10,(30,34),(x+2,24),(x+4,31))
        l(11,(x,18),(x+1,28),(x+6,33))
        g(10,x+5,38,2,3)
    c.place(0,0)
    g(11,32,32,3,7)
    g(5,32,31,2,4)


def pyre(c, f):
    """Coals run outwards through stone before the flame column lifts."""
    p,l,o,r,g = c.poly,c.line,c.oval,c.rect,c.gem
    rng = Random(61)
    t = min(4, f)
    o(1, 32, 43, 18+t*2, 9+t)
    for j in range(11):
        a = j*tau/11 + 0.2
        def point(rad,twist):
            return 32+cos(a+twist)*rad,43+sin(a+twist)*rad*.57
        branch = [point(3,0),point(11,-.08),point(14,.12),point(21,-.09),point(25+t,.03)]
        l(7, *branch, width=4)
        l(8, *branch, width=2)
        l(9, *branch[:2+t])
        l(10, *branch[:2+max(0,t-1)])
        x, y = branch[2]
        r(11,x,y,2)
    if f < 4:
        o(7,32,43,6+t*2,3+t)
        for j in range(4+t):
            x = rng.randint(21,43)
            y = 43-rng.randint(1,9)-f*4
            g(9,x,y,1+j%2,3)
            r(11,x,y,1,2)
        g(10,32,43,3+t,2+t)
        g(11,32,43,1+t,1)
        return
    k = f-4
    for j in (0,6,1,5,2,4,3):
        x = 32 + (j-3)*7
        y = 48-abs(j-3)*2
        h = max(8,[23,42,38,16][k]-abs(j-3)*5+rng.randint(-2,2))
        dx = [3,0,-5,0,2,5,3][j] - k
        p(7,(x-7,y+1),(x-6,y-h*.5),(x-2,y-h*.6),(x+dx,y-h),
          (x+6,y-h*.54),(x+6,y-6),(x+9,y-12),(x+7,y+2))
        p(9,(x-7,y),(x-5,y-h*.5),(x-3,y-h*.35),(x+dx,y-h),
          (x+4,y-h*.6),(x+3,y-h*.3),(x+7,y-h*.5),(x+6,y))
        p(10,(x-6,y-1),(x-4,y-h*.4),(x-1,y-h*.24),(x+dx,y-h*.78),
          (x+4,y-h*.4),(x+2,y-h*.2),(x+6,y-h*.4),(x+4,y+1))
        p(11,(x-4,y),(x,y-h*.46),(x+2,y-7),(x+5,y-11),(x+4,y))
        g(5,x,y-1,2,3+rng.randint(0,3))
    for i in range(17):
        x,y = rng.randint(5,59), rng.randint(7,40)
        g(10 if i%2 else 9,x,y,1,2)
        if i%3==1:
            r(11,x,y-1,1,2)


def sword(c, f):
    """A double-edged ritual sword facing right, plus its two feather blades."""
    p,l,r,g = c.poly,c.line,c.rect,c.gem
    if f>=4:
        # One frame for each phase of the burning wind.
        for j in range(9):
            a = tau*j/9 + f*.8
            u = (f-4)*4 + j*13 % 10 + 4
            x,y = 32 + u*cos(a),32+u*sin(a)
            l(8,(x,y),(x+sin(a)*6,y-cos(a)*6),width=2)
            l(10,(x,y),(x+sin(a)*3,y-cos(a)*3))
            if j%2==0:
                g(11,x,y,1,2)
        return
    if f==3:
        p(7,(14,32),(25,27),(22,23),(36,26),(47,32),(34,38),(22,41),(25,36))
        p(9,(18,32),(27,30),(25,26),(34,28),(46,32),(35,35),(26,38),(27,34))
        p(10,(24,32),(38,29),(47,32),(32,33))
        l(11,(30,30),(46,32),(36,32))
        g(7,28,32,5,3)
        g(11,28,32,2,2)
        return
    white = f > 0
    r(1,6,29,20,7)
    r(8,6,30,20,5)
    for j in range(4):
        l(11,(8+j*3,30),(11+j*3,34))
    g(14,7,32,4,5)
    g(15,7,32,2,3)
    p(1,(19,32),(26,24),(32,26),(43,25),(59,32),(43,39),(32,38),(26,40))
    p(4 if white else 8,(22,32),(26,26),(33,28),(43,26),(58,32),(43,38),(33,36),(26,38))
    p(5 if white else 10,(22,32),(26,26),(33,28),(43,26),(58,32))
    p(11 if white else 9,(25,32),(43,32),(54,32),(42,37),(32,34))
    l(5 if white else 14,(28,36),(43,38),(58,32))
    l(3 if white else 7,(25,32),(48,32))
    for i in (1,-1):
        p(7,(18,32),(16,32+i*11),(11,32+i*16),(22,32+i*12),(27,32+i*4),(25,32))
        p(9,(19,32),(18,32+i*11),(14,32+i*14),(21,32+i*11),(27,32+i*2))
        l(11,(14,32+i*14),(22,32+i*10),(25,32+i*5))
        r(14,20,32+i*8,2,2)
    g(12,22,32,7,7)
    g(14,22,32,6,5)
    g(1,22,32,5,4)
    g(15 if white else 9,22,32,4,2)
    g(5,22,32,1,1)
    if white:
        glint(c, 40 if f==1 else 51,27 if f==1 else 30,4 if f==1 else 2)


def main():
    for hue, prop, attack in [('bronze',bell,rubble),('tide',waterspout,breaker),
                               ('dream',lotus,silk),('ember',pyre,sword)]:
        sheet = Sheet('relic_'+hue,hue,64,64,8,3)
        for frame in range(8):
            heart(sheet.frame(frame),frame,hue)
            sheet.finish()
            prop(sheet.frame(frame+8, outline=prop in (bell,lotus)),frame)
            sheet.finish()
            attack(sheet.frame(frame+16, outline=attack in (sword,silk) and frame<4),frame)
            sheet.finish()
        sheet.save('sprites/titans')


if __name__ == '__main__':
    main()
