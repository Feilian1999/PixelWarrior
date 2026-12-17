"""Indexed layers for the pilgrimage. Frames share neutral stone and pigment ramps."""
from random import Random
from math import sin, cos, tau
from art_grid import Sheet


def tree(c, kind):
    p,l,g,r = c.poly,c.line,c.gem,c.rect
    rng = Random(319+kind)
    j = rng.randint
    # A leaning trunk, exposed roots, and two lit planes of bark.
    p(1,(35,119),(52,112),(61,94),(57,78),(41,66),(31,44),(43,56),
      (56,61),(65,49),(75,31),(73,58),(71,68),(88,60),(108,39),
      (95,62),(80,78),(71,90),(68,106),(78,114),(96,120),(78,119),(61,116),(47,121))
    p(2,(44,117),(60,107),(63,93),(59,75),(66,63),(69,78),(65,103),(56,112))
    l(3,(43,115),(55,111),(64,92),(60,80),(62,75))
    l(3,(65,71),(76,72),(93,59),(97,54))
    l(4,(53,113),(61,100),(62,97))
    l(2,(55,121),(65,111),(69,112),(78,120),(85,123),width=2)
    if kind==2:
        l(1,(63,100),(65,39),(59,24),(67,13),width=5)
        l(3,(60,100),(63,39),(58,24),(65,13))
    def clump(x,y,w,h,lit):
        # Long flat sprays of leaves stepped into tapered planes.
        for k in range(7):
            u=x+j(-w//2,w//2)
            v=y+j(-h//2,h//2)
            a,b=j(max(5,w//3),w//2),j(3,h)
            p(6,(u-a,v),(u-a+5,v-b),(u+a-4,v-b+2),(u+a,v),(u,v+b//3))
            r(7,u-a+2,v-b//2,2*a-3,b//2)
            r(8,u-a+4,v-b+1,2*a-6,max(1,b//2))
            if lit:
                r(9,u-a+3,v-b,2*a-8,2)
        for _ in range(w*2):
            u=x+j(-w+2,w-4)
            v=y+j(-h,0)-int((w-abs(u-x))*.16)
            if v<3 or u<2 or u>121:
                continue
            col = (10 if lit else 8) if j(0,6)==0 else (9 if lit else 7)
            r(col,u,v,j(2,5),j(1,3))
            if j(0,6)==0:
                r(11 if lit else 9,u-1,v-1,2)
    if kind==2:
        bands=[(62,85,43),(66,72,38),(65,60,30),(62,47,27),(69,34,18),(66,22,11)]
        for x,y,w in bands:
            clump(x,y,w,7,True)
            l(2,(x-w,y+3),(x,y+7),(x+w-3,y+1))
        return
    groups=[(37,65,27,13),(82,66,26,13),(102,52,20,12),(23,44,18,12),
            (55,49,31,14),(76,37,25,15),(36,33,20,12),(56,25,20,12)]
    for i,(x,y,w,h) in enumerate(groups):
        l(1,(62,78),(x,y+9),(x-8,y-6),width=3)
        l(3,(61,75),(x,y+9))
        if kind==1:
            for k in range(8):
                u=x+j(-w,w)
                v=y+j(13,34)
                r(7,u,y,2,v-y)
                for a in range(y,v,3):
                    r(j(8,10),u+j(-1,0),a,2,2)
                r(11,u,v+1,1,2)
        clump(x,y,w,h,i not in (0,1))
    # Offerings tied around the trunk.
    l(13,(57,89),(65,91),(73,88),width=2)
    l(14,(58,88),(66,90),(74,87))
    for x,y in [(59,91),(64,92),(70,90)]:
        g(11,x,y+3,1,3)


def pillar(c,x,y,h,w):
    p,l,g,r=c.poly,c.line,c.gem,c.rect
    r(0,x-w-3,y-6,2*w+7,7)
    r(3,x-w-3,y-7,2*w+7,3)
    r(4,x-w-3,y-7,w,1)
    r(1,x-w,y-h,2*w+1,h-7)
    r(2,x-w,y-h,w+3,h-8)
    r(3,x-w,y-h,3,h-8)
    r(4,x-w,y-h,1,h-8)
    for j in (y-h+4,y-18):
        r(0,x-w-1,j,2*w+3,3)
        r(3,x-w-1,j-2,2*w+3,2)
        r(4,x-w-1,j-2,w,1)
    r(1,x-3,y-h+8,6,h-29)
    r(7,x-1,y-h+9,2,h-32)
    g(9,x,y-h+14,3,5)
    g(11,x,y-h+14,1,2)
    r(2,x-w-3,y-h-5,2*w+7,6)
    r(4,x-w-3,y-h-6,2*w+7,2)
    r(5,x-w-2,y-h-6,6)


def gate(c):
    p,l,g,r=c.poly,c.line,c.gem,c.rect
    for flip in (False,True):
        c.place(0,0,flip)
        pillar(c,25,121,79,8)
        p(2,(12,29),(39,29),(59,42),(64,49),(55,49),(30,39),(12,39))
        p(1,(2,10),(17,19),(63,20),(63,34),(19,34),(9,29))
        p(3,(3,12),(17,19),(63,20),(63,27),(17,26),(9,22))
        l(5,(4,13),(17,19),(63,20))
        l(14,(10,27),(21,30),(63,30))
        for x in range(17,60,6):
            r(4,x,24,4,2)
        r(6,10,37,8,31)
        r(8,10,37,6,33)
        r(10,10,37,1,37)
        g(11,13,51,2,6)
        for i in range(10):
            r(13,34+i*3,41+int(sin(i*.2)*10),3,2)
            if i%3==0:
                g(11,35+i*3,46+int(sin(i*.2)*10),1,3)
    c.place(0,0)
    g(1,64,26,13,21)
    g(14,64,26,10,17)
    g(2,64,26,9,15)
    g(9,64,26,5,10)
    g(11,64,26,2,6)


def bell(c):
    p,l,g,r=c.poly,c.line,c.gem,c.rect
    for flip in (False,True):
        c.place(0,0,flip)
        pillar(c,35,118,65,7)
        p(1,(25,47),(30,31),(57,25),(64,23),(64,40),(43,43),(41,48))
        p(3,(26,47),(31,32),(57,26),(64,24),(64,29),(32,37))
        l(14,(29,46),(35,38),(63,33))
        p(1,(62,48),(50,57),(47,85),(41,96),(63,99))
        p(7,(62,50),(51,58),(49,85),(43,94),(63,96))
        p(8,(63,50),(52,58),(50,82),(62,86))
        l(10,(62,51),(54,58),(53,76),width=2)
        l(9,(51,64),(63,66),width=2)
        l(10,(47,88),(63,91),width=2)
        l(11,(44,92),(63,95))
    c.place(0,0)
    r(13,62,38,4,15)
    g(10,64,44,3,6)
    g(15,64,75,5,8)
    g(11,64,101,3,5)


def arc(c):
    p,l,g,r=c.poly,c.line,c.gem,c.rect
    for flip in [False,True]:
        c.place(0,0,flip)
        pillar(c,17,121,54,7)
        for i in range(8):
            a=i*tau/32
            def pt(b,u):
                return 64-u*cos(b),62-u*sin(b)
            vs=[pt(a,40),pt(a,56),pt(a+.18,56),pt(a+.18,40)]
            p(2 if i%2 else 3,*vs)
            l(4,*vs[1:3],width=2)
            l(8,pt(a,46),pt(a+.18,46),width=2)
            g(10,*pt(a+.09,51),1,1)
    c.place(0,0)
    g(1,64,18,9,15)
    g(10,64,18,5,10)
    g(5,64,18,2,4)


def flower(c):
    p,l,g,r=c.poly,c.line,c.gem,c.rect
    rng=Random(51)
    for i in range(14):
        x,y=rng.randint(34,94),rng.randint(68,118)
        p(7,(59,115),(x,y),(64,112))
        l(9,(60,115),(x,y))
    for x,y in [(43,92),(81,83),(60,73)]:
        for i in range(7):
            a=tau*i/7
            def pt(b,u):
                return x+u*cos(b),y+u*sin(b)*.81
            p(8,(x,y),pt(a-.53,10),pt(a,16),pt(a+.5,10))
            l(10,pt(a-.53,11),pt(a,16),pt(a+.5,10))
            l(9,(x,y),pt(a,14))
        g(11,x,y,5,4)
        g(15,x,y,2,3)


def lantern(c):
    p,l,g,r=c.poly,c.line,c.gem,c.rect
    pillar(c,64,119,33,6)
    r(1,55,61,18,20)
    r(9,57,64,13,14)
    r(10,58,65,10,11)
    r(11,59,66,6,9)
    r(1,64,64,1,14)
    p(1,(47,62),(57,57),(64,46),(71,57),(81,62))
    p(3,(47,61),(57,56),(64,46),(69,56),(61,59))
    l(4,(47,61),(57,56),(64,46))
    g(14,64,48,2,4)


if __name__=='__main__':
    sheet=Sheet('grove','tide',128,128,4,3)
    for i,draw in enumerate([lambda c: tree(c,0),lambda c: tree(c,1),lambda c: tree(c,2),
                             gate, bell, arc, flower, lantern,
                             lambda c: pillar(c,64,121,95,11),lambda c: pillar(c,64,121,45,9),
                             lambda c: pillar(c,64,121,68,7),lambda c: pillar(c,64,121,35,8)]):
        draw(sheet.frame(i))
        sheet.finish()
    sheet.save('terrain')
