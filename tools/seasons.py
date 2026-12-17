"""The witness tree. Five separately colored tile layers (each 20 × 9 tiles)."""
from math import cos, sin, tau
from random import Random
from art_grid import Sheet

R = Random(98)
j = R.randint
s = Sheet("witness", "ember", 320, 144, 1, 5)
p,l,g,r,o = s.poly, s.line, s.gem, s.rect, s.oval


def branch(a, b, c, width):
    # Tapered, angular limbs, with two bark planes and a lit edge.
    x,y = a
    u,v = b
    h,k = c
    p(1,(x-width,y),(x+width,y),(u+width//2,v+width//2),c,(u-width//2,v-width//2))
    p(2,(x-width,y),(x,y),(u,v+width//3),c,(u-width//3,v-width//3))
    l(3,(x-width,y),(u-width//3,v-width//3),c)
    l(4,(x-width,y-1),(x-width+(u-x)//2,y+(v-y)//2))


def metal():
    # An astronomical ring, broken into etched arcs.
    for radius,c in [(57,2),(55,13),(52,3),(46,13),(44,14),(34,13)]:
        o(c,160,66,radius,radius,1)
    for i in range(60):
        a=i*tau/60
        def at(k):
            return 160+k*cos(a),66+k*sin(a)
        l(14 if i%5==0 else 13,at(49),at(58 if i%5==0 else 52))
        if i%5==0:
            g(11,*at(54),2,3)
    for i in range(14):
        # Shallow altar stairs.
        x=99+i*8
        r(1,x,122,10,9)
        r(3,x,121,9,3)
        r(4,x,121,6)
        r(2,x-4,126,10,4)
        r(4,x-4,126,7)
        r(3,x-8,131,11,4)
    for flip in (False,True):
        s.place(0,0,flip)
        for x,y,k in [(17,119,42),(74,122,21),(104,121,12)]:
            r(1,x-8,y-k,16,k)
            r(2,x-7,y-k,9,k)
            r(3,x-6,y-k,4,k)
            r(4,x-7,y-k,1,k)
            r(1,x-11,y,22,4)
            r(4,x-10,y,21,2)
            r(3,x-10,y-k,20,4)
            r(5,x-10,y-k,9)
            g(13,x,y-k-6,4,9)
            g(11,x,y-k-7,2,6)
            r(9,x-1,y-k+5,2,k-10)
        for i in range(13):
            x = 20+i*4
            y = 83+int(16*sin(i*.18))
            r(13,x,y,4,1)
            if i%3==1:
                g(14,x,y+4,1,4)
    s.place(0,0)


def trunk():
    branch((145,119),(134,73),(112,33),14)
    branch((146,92),(107,65),(60,60),10)
    branch((123,78),(79,70),(39,46),6)
    branch((146,87),(153,58),(140,12),9)
    branch((174,99),(184,70),(234,32),12)
    branch((182,87),(216,69),(269,55),8)
    branch((209,75),(250,69),(284,44),5)
    branch((166,88),(156,62),(173,18),10)
    branch((159,70),(180,56),(203,25),6)
    # Braided roots.
    for side in (-1,1):
        for i in range(7):
            x = 160+side*j(2,18)
            y = j(72,110)
            ex = 160+side*j(35,96)
            ey = j(116,134)
            u = 160+side*j(19,40)
            v = j(106,117)
            p(1,(x,y),(x-side*9,y+16),(u,v+7),(ex,ey),(u+side*8,v))
            l(3,(x,y),(u,v),(ex,ey),width=2)
            l(4,(u,v),(u+(ex-u)//2,v+(ey-v)//2))
            l(2,(x-side*4,y+6),(u,v+4),(ex,ey))
    p(1,(157,64),(170,58),(172,81),(163,95),(160,121),(143,117),(149,94))
    p(2,(151,78),(160,67),(157,89),(149,111),(141,119),(143,106))
    l(4,(154,80),(158,68),(167,61))
    l(3,(176,80),(164,96),(164,106),(175,117),(201,122),width=2)
    for x in [127,138,149,160,171,182,193]:
        y = 83+int(10*cos((x-160)*.055))
        g(14,x,y+5,2,6)
        g(11,x,y+5,1,3)
    l(13,(114,77),(141,91),(161,94),(180,91),(209,74),width=2)
    l(14,(114,77),(141,91),(161,94),(180,91),(209,74))
    g(1,160,90,10,16)
    g(14,160,90,9,15)
    g(2,160,90,7,13)
    g(9,160,90,4,8)
    g(11,160,90,2,4)


def crown(x,y,w,h,sun):
    # Brush clusters along three steps. No antialiasing or dither.
    for i in range(35):
        u=x+j(-w+9,w-9)
        v=y+j(-h+4,h-4)+round(abs(x-u)*.14)
        extent=j(6,14)
        r(6,u-extent,v,2*extent,j(3,8))
        r(7,u-extent+2,v-4,2*extent-4,5)
        r(8,u-extent+4,v-6,2*extent-8,4)
        if v<y+3:
            r(9 if sun else 8,u-extent+5,v-7,extent,3)
        if j(0,4)==0:
            g(9,u,v+6,1,3)
    for i in range(w*2):
        u=x+j(-w,w)
        v=y+j(-h-2,1)+round(abs(x-u)*.14)
        col=R.choice([9,9,10,10,11]) if sun else R.choice([7,8,8,9])
        r(col,u,v,j(2,5),j(1,2))
        if i%5==0:
            r(11 if sun else 10,u+2,v-1,2,1)


def tassel(x,y,h):
    r(13,x,y,1,h)
    g(10,x,y+h-8,2,4)
    r(9,x-1,y+h-3,3,7)
    r(11,x-1,y+h-3,1,4)
    g(11,x,y+h+6,1,2)


s.frame(0)
metal()
trunk()
s.finish()
for layer, boughs in enumerate([
    [(57,62,31,12),(97,58,34,14),(46,49,25,12),(87,42,31,13),(121,47,26,12)],
    [(218,58,40,14),(267,58,29,13),(201,48,24,12),(242,38,30,14),(282,43,22,11)],
    [(137,38,28,13),(174,43,35,11),(192,29,29,12),(156,23,28,13)]
],1):
    s.frame(layer)
    for i,(x,y,w,h) in enumerate(boughs):
        for k in range(3):
            tassel(x+j(-w+4,w-4), y, j(24,43))
        crown(x,y,w,h,i>=2)
    s.finish()
s.frame(4)
for i in range(24):
    x=30+i*11
    y=125+j(-5,6)
    for k in range(7):
        a,b=x+j(-6,6),y+j(-3,3)
        r(6,a,b,5,2)
        r(8,a+2,b-3,2,4)
        if k%2:
            g(9,a+2,b-4,2,2)
            r(11,a+2,b-4)
s.finish()
s.save('terrain')
