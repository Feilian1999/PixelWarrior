"""Original endgame actors. Run with tools/.venv/bin/python tools/vesper.py.

All coordinates are on the 1:1 pixel grid. Hands have four fingers and a
separately articulated thumb. The two halves of the mask stay registered
with the underlying face while they slide apart.
"""
from math import sin, cos, tau
from art_grid import Sheet


def face(s, frame):
    p,l,r,g,o = s.poly,s.line,s.rect,s.gem,s.oval
    eyes = [0, 2, 5, 7, 4, 2, 8, 0, 6, 6][frame]
    split = frame in (8,9)
    broken = frame in (5,6,8,9)
    if frame == 7:
        # A receding, empty reliquary behind the mask.
        for radius, col in [(51,0),(49,12),(46,1),(41,13),(39,1),(35,6),(31,0),(27,7),(26,1),(20,0)]:
            o(col,64,63,radius,round(radius*1.06))
        for i in range(24):
            a = i*tau/24
            def pt(rr):
                return (64+rr*cos(a),63+rr*1.06*sin(a))
            l(13,pt(42),pt(49))
            if i%3 == 0:
                g(14,*pt(46),3,4)
                g(10,*pt(46),1,2)
            l(7,pt(22),pt(29))
            if i%4 == 0:
                g(8,*pt(24),1,2)
        return
    for flip in ([frame==9] if split else [False,True]):
        s.place(0,0,flip)
        # Ribbons of fossilized hair, and the two branches of the crown.
        p(1,(62,20),(35,17),(13,39),(7,81),(19,72),(9,105),(29,93),(47,114),(63,118))
        for i in range(5):
            u = 13+i*4
            v = 63+i*7
            p(2,(u,45),(u-6,v+19),(u+3,v+10),(u+8,53))
            l(3,(u+1,51),(u-3,v+13),(u+1,v+8))
        p(0,(43,43),(19,38),(5,18),(8,45),(24,59),(40,55))
        p(12,(16,43),(7,25),(11,44),(27,55),(37,43))
        p(14,(8,26),(14,39),(30,48),(18,45))
        p(0,(38,44),(18,24),(19,4),(36,26),(47,30))
        p(13,(38,42),(21,24),(20,9),(32,27),(44,33))
        p(10,(20,9),(35,27),(43,30),(36,34),(29,28))
        p(12,(20,11),(26,28),(35,38),(27,34),(20,24))
        l(11,(20,7),(29,20),(36,26))
        # Deep indigo bevel around the porcelain.
        p(1,(64,16),(45,19),(26,32),(16,58),(22,82),(34,98),(49,113),(64,123))
        p(13,(64,17),(44,20),(28,31),(19,53),(24,82),(40,102),(64,120))
        p(2,(64,19),(40,25),(26,41),(22,63),(29,86),(46,106),(64,119))
        # Planes of the cheek, temple, nose and chin.
        p(3,(64,24),(44,26),(29,41),(24,63),(30,83),(44,100),(64,116))
        p(4,(64,24),(44,27),(30,42),(28,57),(34,78),(45,95),(64,113))
        p(5,(64,25),(47,28),(37,36),(35,52),(51,63),(58,78),(64,82))
        p(4,(63,37),(51,45),(56,60),(64,79))
        p(5,(63,43),(57,48),(61,68),(63,72))
        p(3,(29,61),(40,72),(50,76),(42,88),(34,80))
        p(5,(39,76),(54,73),(59,83),(55,90),(46,93),(48,87))
        p(5,(49,95),(63,90),(63,109),(57,106))
        p(4,(42,83),(51,85),(46,90))
        p(3,(55,84),(59,77),(62,81),(63,84))
        l(2,(57,82),(60,82),(63,85))
        # Narrow tilted eyes below a carved brow. Shape changes before color.
        p(3,(29,50),(41,53),(56,62),(54,67),(38,63))
        p(2,(28,47),(42,51),(55,60),(41,56))
        l(5,(30,46),(43,50),(54,56))
        p(0,(29,54),(41,59-eyes//2),(53,64),(54,67),(46,68+eyes//2),(37,65),(31,60))
        if eyes:
            p(9 if flip else 15,(34,59),(42,61-eyes//3),(51,65),(44,65+eyes//2),(39,64))
            g(1,43,63,2,max(1,eyes//2))
            r(5,41,61,2,1)
        l(2,(32,61),(39,68),(49,70),(53,69))
        l(5,(32,64),(38,69),(44,71))
        l(7 if flip else 3,(41,70),(41,73),(44,78),(44,82))
        # Inlaid side plates, copper chains and drops.
        for i in range(3):
            x,y = 24-i*4,46+i*9
            g(0,x,y,7,10)
            g(13,x,y,6,8)
            g(1,x,y,5,7)
            l(10,(x-4,y),(x,y-7),(x+3,y-2))
            g(14,x,y,2,4)
        for x,h in [(14,24),(21,35)]:
            l(0,(x,70),(x,70+h),width=3)
            for y in range(70,70+h,4):
                r(13,x,y,1,3)
                r(14,x,y,1,1)
            g(0,x,71+h,4,9)
            g(14,x,71+h,3,7)
            g(1,x,71+h,2,5)
            g(15 if not flip else 10,x,71+h,1,3)
        l(3,(50,94),(57,91),(63,92))
        l(1,(52,94),(60,94),(63,95))
        l(4,(55,99),(60,98),(63,98))
        # Asymmetric mineral fractures. The split runs between the two eyes.
        if flip:
            l(2,(35,36),(38,46),(34,49),(40,56))
            l(3,(37,47),(42,45),(46,47))
            l(2,(30,79),(39,76),(44,80),(50,77))
            l(3,(42,79),(41,85))
        else:
            l(2,(45,102),(47,98),(44,93),(46,87),(43,85))
            l(3,(47,98),(52,99),(53,96))
            l(3,(58,44),(53,49),(51,54))
        if broken:
            l(0,(64,42),(60,52),(63,58),(59,70),(64,79),(61,88),(64,95),(60,104),(63,114),width=2)
            l(8,(63,44),(59,52),(62,59),(58,70),(63,78))
            l(1,(59,70),(51,74),(48,70),(43,71))
            l(1,(62,89),(55,86),(54,78))
        # Serpentine headdress and fan in front of the hair.
        p(1,(63,9),(48,14),(27,31),(45,32),(63,49))
        p(12,(63,11),(47,17),(31,29),(47,31),(63,45))
        l(14,(32,29),(45,28),(63,42))
        for i in range(3):
            x,y=39+i*7,26-i*5
            g(1,x,y,4,4)
            g(10,x,y,3,2)
            r(11,x-1,y-1,2,1)
        p(0,(64,2),(49,25),(64,49))
        p(13,(64,5),(51,25),(64,46))
        l(10,(63,7),(53,25),(63,44))
        p(1,(64,12),(56,25),(64,40))
        p(15 if not flip else 9,(64,16),(59,25),(64,36))
        p(5,(64,16),(61,24),(64,27))
    s.place(0,0)
    if split:
        # Clip only at the engraved centre seam.
        s.d.rectangle((64 if frame==8 else 0,0,127 if frame==8 else 63,127),fill=(0,0,0,0))


def lock(s,frame):
    p,l,r,g,o = s.poly,s.line,s.rect,s.gem,s.oval
    closed = frame%2==1
    dark = frame>11
    metal,shine = (3,4) if dark else (13,14)
    radius = 14 if closed else 18
    for index,col in [(0,0),(1,metal),(3,1),(4,shine),(6,12),(8,1)]:
        o(col,64,64,radius-index,21-index)
    o(0,64,64,6,10)
    for i in range(8):
        a=i*tau/8
        x,y=64+(radius-2)*cos(a),64+19*sin(a)
        g(1,x,y,2,3)
        r(shine,x-1,y-1,2,2)
    for k in (-1,1):
        x=64+k*(radius-4)
        p(0,(x-4,59),(x+4,59),(x+5,71),(x-5,71))
        r(metal,x-3,61,7,8)
        r(shine,x-3,61,6,2)
        r(1,x-2,65,5,2)
    if closed:
        g(10 if not dark else 15,64,64,6,10)
        g(5,64,64,2,5)
    elif dark:
        o(4,64,64,6,7)
        o(1,67,62,6,7)
    else:
        o(10,64,64,5,5)
        o(11,63,63,2,2)
        for i in range(4):
            g(10,64+round(8*cos(tau*i/4)),64+round(8*sin(tau*i/4)),1,1)


def rift(s, k):
    """Split the floor into a ragged shore. The lower lip hides the fall."""
    p, l, g = s.poly, s.line, s.gem
    reach = min(1, (k+1)/5)
    for j in range(13):
        a = tau*j/13 + 0.2
        u, v = cos(a)*reach, sin(a)*reach
        x, y = 64+u*32, 64+v*22
        dx = 6 if j % 2 else -4
        route = [(64,64), (x,y), (x+12*u+dx*v, y+8*v),
                 (x+16*u, y+14*v), (64+u*60, 64+v*(45-j%4*5))]
        l(0, *route, width=2)
        l(3, *[(x+1,y-1) for x,y in route[1:]])
        if j % 2:
            l(1, route[2], (x+17*u+dx, y+9*v-3), (x+22*u+dx, y+13*v))
    if k < 1:
        return
    w = [0, 7, 16, 25, 34, 42, 46, 48][k]
    h = round(w*0.55)
    for scale, y, shade in [(1,0,0), (.96,-1,4), (.93,0,2), (.86,2,1), (.79,4,0)]:
        points = []
        for j in range(36):
            a = tau*j/36
            q = scale*(1 - (j*7%5)*.023)
            points.append((64+cos(a)*w*q, 64+y+sin(a)*h*q))
        p(shade, *points)
    for j in range(10):
        a = tau*(j+.2)/10 + 0.02*k
        x, y = 64+w*.79*cos(a), 64+h*.77*sin(a)
        if y < 59:
            l(2, (x,y), (x,y+3+j%6))
            l(3, (x+1,y), (x+1,y+2))
            if k > 4:
                g(15 if j%2 else 4, x, y+6+(j*7+k*3)%11, 1, 2)
        elif y > 69:
            l(3, (x-2,y+1), (x+3,y))
            if k > 4:
                g(5, x, y-4, 1, 1)
    for j in range(14):
        a = tau*(j+.5)/14
        x = 64+(w+7+j%4)*cos(a)
        y = 64+(h+6)*sin(a) - (3+j%7)*sin(k*.44)
        p(0, (x-3,y), (x-1,y-4), (x+3,y-2), (x+2,y+2))
        l(3, (x-2,y), (x-1,y-3), (x+2,y-2), (x+1,y+1))
        l(4, (x-1,y-3), (x+1,y-2))


def masks():
    s=Sheet('unseen','vesper',128,128,4,6)
    for i in range(24):
        s.frame(i)
        if i<10:
            face(s,i)
        elif i<14:
            lock(s,i)
        elif i>=16:
            rift(s,i-16)
        else:
            # The door in the witness tree, dry or awake.
            for flip in (False,True):
                s.place(0,0,flip)
                s.poly(1,(64,22),(48,31),(36,49),(32,82),(64,88))
                s.line(13,(64,19),(42,34),(33,51),(29,82),width=5)
                s.line(14,(64,20),(42,35),(34,50),(30,82))
                for j in range(6):
                    s.rect(2,32,48+6*j,7,5)
                    s.rect(4,33,48+6*j,5,1)
                for j in range(7):
                    y=65+j*5
                    s.rect(2,64-(13+j*3),y,14+j*3,5)
                    s.rect(3,64-(13+j*3),y,14+j*3,3)
                    s.rect(4,64-(13+j*3),y+2,14+j*3,1)
                s.line(3,(7,93),(23,75),(26,44),(42,33),(60,26),width=3)
                s.line(1,(3,93),(21,75),(25,44),(42,31),(60,25),width=2)
                s.gem(1,29,79,6,10)
                s.gem(14,29,77,4,7)
                s.gem(10 if i==14 else 15,29,77,2,5)
            s.place(0,0)
            s.gem(1,64,24,9,14)
            s.gem(14,64,24,7,12)
            s.gem(10 if i==14 else 15,64,24,4,8)
        s.finish()
    s.save('sprites/titans')


def hand(s,frame):
    """Four jointed digits, an opposing thumb and a mineral cuff."""
    p,l,r,g,o = s.poly,s.line,s.rect,s.gem,s.oval
    dark = frame >= 8
    s.place(0,0,dark)
    k = frame%8
    curl = [.28,.07,0,.32,.66,1,.85,.48][k]
    spread = [.32,.78,1,.5,.25,.02,.08,.22][k]
    shade,base,edge,light = (1,2,3,4) if dark else (2,3,4,5)
    metal,glint,gem = (3,4,15) if dark else (13,14,10)

    # Roots grow through the broken forearm. A fluted cuff contains the wrist.
    for j in range(6):
        x=24+j*10
        p(0,(x-3,40),(x+3,9+j%3*3),(x+11,3+j%2*6),(x+6,20),(x+13,37))
        l(base,(x,34),(x+5,12),(x+10,6+j%2*6),width=2)
        l(edge,(x,33),(x+6,13))
    p(1,(22,16),(87,12),(98,45),(22,51))
    for y in [17,26,34]:
        p(0,(19,y+3),(48,y-5),(86,y-4),(94,y+3),(91,y+9),(24,y+15))
        p(metal,(20,y+4),(48,y-3),(85,y-3),(92,y+3),(91,y+6),(24,y+12))
        l(glint,(21,y+4),(43,y-2),(83,y-2),(91,y+2),width=2)
        l(12 if not dark else 2,(26,y+9),(53,y+2),(91,y+4),width=3)
        for x in (31,48,68,82):
            g(1,x,y+4 if x<40 else y+1,3,3)
            r(glint,x-1,y+3 if x<40 else y,2,2)
    # Splayed palm, heel and five thenar planes.
    p(0,(20,46),(38,30),(78,30),(97,47),(103,66),(92,85),(45,97),(19,80),(15,61))
    p(shade,(21,46),(39,31),(75,32),(96,48),(101,67),(90,84),(43,95),(20,79),(17,60))
    p(base,(21,47),(41,32),(79,34),(95,52),(89,73),(56,87),(28,77))
    p(edge,(23,46),(44,33),(76,35),(87,46),(69,69),(30,67))
    p(light,(25,47),(45,35),(57,36),(39,55),(37,65),(27,61))
    p(light,(53,38),(76,36),(84,46),(71,52),(62,67))
    l(shade,(27,55),(36,61),(58,60),(71,50),(90,51))
    l(shade,(84,52),(68,61),(62,76))
    p(0,(54,39),(83,45),(81,61),(61,77),(47,71),(31,50))
    p(metal,(54,40),(81,46),(80,60),(61,75),(48,70),(33,51))
    p(1,(55,42),(78,47),(76,58),(60,72),(50,68),(36,52))
    for j in range(3):
        l(glint,(37+j*3,53),(48+j*2,66-j*3),(57,70-j*3))
    # A crescent in one palm, a sun and four stone sockets in the other.
    o(0,60,56,13,14)
    o(metal,60,56,12,13)
    o(1,60,56,10,11)
    if dark:
        o(15,60,56,7,8)
        o(1,64,53,7,8)
        g(5,65,53,2,3)
        for i in range(4):
            x=24+i*19
            l(0,(x,38),(x+6,42),(x+3,49),(x+8,52))
    else:
        for i in range(8):
            a=i*tau/8
            l(9,(60+6*cos(a),56+6*sin(a)),(60+9*cos(a),56+9*sin(a)))
        o(10,60,56,5,5)
        o(11,59,55,3,3)
        for x,y in [(33,44),(49,39),(65,38),(81,41)]:
            g(0,x,y,8,10)
            g(14,x,y,7,9)
            g(12,x,y,6,8)
            g(1,x,y,5,6)
            l(10,(x-6,y),(x,y-8),(x+5,y))
    if dark:
        for i in range(3):
            x=25+i*3
            l(0,(x,52),(x-11,63),(x-14,82),(x-21,92),width=4)
            l(3,(x,52),(x-12,63),(x-15,84),(x-20,90))

    def segment(a,b,rad,cap):
        # Build bevels perpendicular to each bone, including a curved knuckle.
        x,y = a
        u,v = b
        dist = max(1,((u-x)**2+(v-y)**2)**.5)
        nx,ny = (v-y)/dist,(x-u)/dist
        def at(d,t):
            return (x+(u-x)*t+d*nx,y+(v-y)*t+d*ny)
        p(0,at(-rad,0),at(rad,0),at(rad-1,.88),at(rad*.48,1.07),at(-rad*.45,1.07),at(-rad+1,.88))
        o(0,x,y,rad,rad*.65)
        o(base,x,y,rad-1,rad*.65-1)
        p(shade,at(1-rad,0),at(rad-1,0),at(rad-2,.87),at(3,1),at(-4,1),at(2-rad,.87))
        p(base,at(1-rad,0),at(rad-3,0),at(rad-3,.7),at(0,1),at(2-rad,.83))
        p(edge,at(2-rad,.03),at(0,.04),at(1,.69),at(4-rad,.9))
        l(light,at(3-rad,.06),at(2-rad,.2),at(4-rad,.7))
        if cap:
            p(0,at(3-rad,.23),at(rad-4,.2),at(rad-4,.66),at(0,1.05),at(3-rad,.7))
            p(metal,at(4-rad,.25),at(rad-5,.24),at(rad-5,.69),at(0,.9),at(4-rad,.65))
            l(glint,at(4-rad,.56),at(4-rad,.25),at(rad-6,.25))
            if dark:
                l(15,at(0,.29),at(0,.65))
        else:
            l(shade,at(1-rad,.5),at(1,.62),at(rad-3,.42))
            l(light,at(1-rad,.45),at(0,.57))
            l(0,at(-rad,.83),at(1,.94),at(rad-2,.83),width=2)
            l(glint,at(-rad,.74),at(1,.83),at(rad-2,.72))

    for j,(x,y,length) in enumerate([(26,72,34),(43,76,42),(62,75,47),(82,70,43)]):
        dx = (j-1.4)*9*spread
        tuck = curl*(60-x)*.18
        mid = x+dx*.42+tuck, y+length*(.44-.18*curl)
        tip = x+dx+tuck, y+length*(1.0-.49*curl)
        segment((x,y),mid,9 if j==0 else 10,False)
        segment(mid,tip,8 if j==0 else 9,True)
        if curl>.64:
            g(1,x+tuck,y-3,7,6)
            g(metal,x+tuck,y-4,6,5)
            g(glint,x+tuck-1,y-5,4,3)
    thumb_mid = (106-11*curl+3*spread,59+6*curl)
    thumb_tip = (111-42*curl+5*spread,80+3*spread-6*curl)
    segment((87,48),thumb_mid,12,False)
    segment(thumb_mid,thumb_tip,11,True)
    if k in (2,5):
        for x,y in [(18,37),(43,24),(74,22),(95,37)]:
            g(gem,x,y,2,4)
            r(5,x,y,1,2)
    s.place(0,0)


def hands():
    s=Sheet('grasp','vesper',128,128,4,4)
    for i in range(16):
        s.frame(i)
        hand(s,i)
        s.finish()
    s.save('sprites/titans')


def relics():
    s=Sheet('relic_vesper','vesper',64,64,8,4)
    p,l,r,g,o=s.poly,s.line,s.rect,s.gem,s.oval
    for i in range(32):
        # Tide strips meet at x=2 and x=61. Ink only the top and bottom
        # contours so there is no vertical bar between adjacent strips.
        s.frame(i, outline=not 8 <= i < 16)
        k=i%4
        if i<8:
            # A seed in a split brass pod, moving independently of the mask.
            w = [1,3,5,8,9,10,9,8][i]
            for side in (False,True):
                s.place(0,0,side)
                x=31-w
                p(0,(x+4,12),(x-7,22),(x-9,36),(x+3,51),(x,37))
                p(13,(x+3,14),(x-5,22),(x-7,35),(x+1,47),(x-2,33))
                l(10,(x+2,16),(x-4,24),(x-6,35),(x,45))
                l(5,(x+1,17),(x-3,23))
                g(15,x-7,30,2,3)
            s.place(0,0)
            g(1,32,32,w,14)
            g(8,32,32,max(1,w-1),12)
            g(10,32,32,max(1,w-3),10)
            g(5,32,32,max(1,w-5),8)
            if i>=3:
                for j in range(6):
                    a=tau*j/6+i*.43
                    g(15 if j%2 else 10,32+23*cos(a),32+18*sin(a),1,2)
        elif i < 12:
            # Sunlight through the lip of the moving tide. All four poses
            # share a crest height and derivative at the splice.
            for x in range(2, 62):
                a = tau * (x-2) / 59
                m = sin(a/2)**2
                y = round(34 + sin(a)*2 + m*(4*sin(a*2 + k*1.57) + 2*cos(a*4 - k)))
                tail = round(11 + 3*m*sin(a*3 + k))
                r(0, x, y-tail-1, 1, tail+9)
                for dy, col in [(-tail, 6), (-7, 7), (-4, 8), (-1, 9), (2, 10), (4, 11)]:
                    r(col, x, y+dy, 1, 7-dy)
            for j in range(4):
                f = (j*3 + k) % 4
                x = 8 + 14*j + f
                y = 20 + f*2 + (j%2)*2
                p(6, (x-5,25), (x-2,y-3), (x+3,y-5), (x+1,y), (x+5,26))
                p(8, (x-6,28), (x-1,y-2), (x+2,y-3), (x,y+1), (x+5,27))
                l(9, (x-5,28), (x,y-2), (x-1,y+3), (x+4,28))
                l(10, (x-4,28), (x,y), (x,y+5))
                g(11, x-1, y-7, 1, 2)
                r(10, x+3, y-10, 1, 2)
                g(15 if j%2 else 5, x+3, y+4, 1, 1)
        elif i < 16:
            # The shadow travels upward, pulling broken fingers against
            # the current. A continuous dark palm links the talons.
            for x in range(2, 62):
                a = tau * (x-2) / 59
                y = round(34 + sin(a)*2 + sin(a/2)**2 * cos(3*a+k)*3)
                r(0, x, y-3, 1, 13)
                r(2, x, y-2, 1, 11)
                r(1, x, y, 1, 8)
                r(3, x, y+7, 1, 1)
            for j in range(5):
                x = 8 + j*12
                y = 21 + round(sin(k*1.57 + j*1.8)*6)
                p(0, (x-6,35), (x-4,y+4), (x+3,y-5), (x+1,y+3), (x+5,36))
                l(3, (x-5,33), (x-3,y+4), (x+2,y-3), (x,y+3))
                l(4, (x-2,y+4), (x+1,y-1))
                l(2, (x-3,35), (x-1,y+6), (x+3,33))
                r(4, x+4, y+4, 1, 2)
            g(0, 32, 37, 14, 5)
            g(3, 32, 37, 10, 4)
            g(4, 32, 37, 8, 3)
            g(5, 32, 37, 5, 2)
            g(0, 32, 37, 1, 3)
        elif i<20:
            w=[10,8,5,8][k]
            g(5,32,32,w+2,21)
            g(1,32,32,w+1,20)
            g(3,32,32,w,19)
            p(5,(32,14),(32-w,31),(32,34))
            p(1,(32,14),(32,34),(32+w,31))
            p(0,(32-w,31),(32,50),(32,34))
            p(4,(32+w,31),(32,50),(32,34))
            l(5,(32,15),(32,34),(32+w,31))
            for j in range(3):
                a=tau*j/3+k*1.57
                g(5,32+17*cos(a),32+20*sin(a),1,3)
        elif i<24:
            # Pieces shed by the porcelain mask.
            x,y=32,32
            w=8+k*2
            p(1,(x-w,y),(x-3,y-w-4),(x+w-2,y-w),(x+w,y+3),(x,y+w),(x-w,y+4))
            p(3,(x-w+1,y),(x-3,y-w-2),(x+w-3,y-w+1),(x+w-1,y+2),(x,y+w-1))
            p(4,(x-w+1,y),(x-3,y-w-2),(x+w-3,y-w+1),(x+1,y))
            p(5,(x-w+1,y),(x-3,y-w-2),(x+1,y-w+2),(x-2,y-3))
            l(2,(x+3,y-w+1),(x+5,y-1),(x+2,y+1),(x+4,y+6))
        elif i<28:
            down = (k%2)==1
            rim = (15 if down else 4) if k>=2 else (10 if down else 14)
            y = 33 if down else 30
            o(0,32,36,27,15)
            o(2,32,35,26,14)
            o(rim,32,y,26,14)
            o(1,32,y,24,12)
            o(3 if not down else 2,32,y,20,10)
            for j in range(10):
                a=j*tau/10
                r(1,32+24*cos(a),y+13*sin(a),2,2)
            o(rim,32,y,8,6)
            if k>=2:
                o(2,36,y-2,7,5)
            else:
                o(5,32,y,4,3)
                for j in range(6):
                    a=j*tau/6
                    g(rim,32+12*cos(a),y+8*sin(a),2,1)
        else:
            for j in range(12):
                a=j*tau/12
                reach=11+5*k
                u,v=32+cos(a)*reach,32+sin(a)*reach*.5
                l(2,(32+cos(a)*(reach-9),32+sin(a)*(reach-9)*.5),(u,v))
                y=v-(4+j%4)*sin((k+1)*.69)
                g(13 if j%2 else 3,u,y,3-k//2,3)
                r(14 if j%2 else 5,u-1,y-2,2,1)
        s.finish()
    s.save('sprites/titans')


if __name__ == '__main__':
    masks()
    hands()
    relics()
