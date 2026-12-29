"""Native-pixel fixtures. Faces and pivots share the street's 24:12 projection."""
from random import Random

def paint(p,kind,w,h):
    box,face,line,xy,oval,glow=p.box,p.face,p.line,p.xy,p.ellipse,p.glow
    rng=Random(kind)
    wood,edge,iron,bronze,dark,paper='#976343','#d7a870','#778388','#bd8950','#232933','#e5d7ac'
    red,jade,cream='#a44037','#376968','#eadabb'
    def cabin(col,ht,top=None):
        box(0,0,w,h,ht,col)
        box(-.025,-.01,w+.05,h+.03,2,top or edge,z=ht)
        face(0,0,h,w,2,0,dark)
    def legs(ht):
        for u in (.05,w-.17):
            for v in (.04,h-.16):box(u,v,.11,.11,ht,'#785344')
    def drawer(x,y,l,z,col):
        face(0,x,y,l,6,z,dark)
        face(0,x+.03,y,l-.06,5,z+1,col)
        face(0,x+l*.37,y,l*.26,1,z+3,'#e4ba7a')
    def bottle(x,y,z,c):
        box(x,y,.12,.13,5,c,z=z)
        box(x+.02,y+.03,.08,.07,2,paper,z=z+5)
        face(0,x,y+.13,.12,2,z+2,cream)
    def dial(x,y,z,sz):
        u,v=p.P(x,y,z)
        for d,c in [(sz+2,dark),(sz+1,bronze),(sz,paper)]:
            p.d.ellipse((u-d,v-d,u+d,v+d),c)
        p.d.line([(u-3,v-2),(u,v),(u+1,v-4)],dark,1)
        p.d.point((u,v+sz-1),red)
    def paper_stack(x,y,z):
        box(x,y,.44,.32,2,'#c8b58a',z=z)
        for i in range(3):xy(x+.04,y+.04+i*.07,.31,.03,z+2,'#635b53')
    if kind in ('bed','stove','books'):
        p.furniture({'bed':'bed','stove':'kitchen','books':'shelf'}[kind],w,h)
    elif kind=='chair':
        oval(.44,.41,1,11,5,'#344451')
        box(.32,.33,.22,.23,11,iron)
        box(.02,.04,.83,.75,4,'#bf5440','#853a32','#572f30',10)
        box(.03,.01,.79,.14,14,'#d77849','#963f38','#682f2a',12)
        for x in (.04,.76):
            box(x,.21,.08,.47,5,iron,z=12)
            box(x-.03,.2,.14,.52,2,dark,z=17)
    elif kind=='mirror':
        cabin(wood,12,'#d3be95')
        face(0,0,.04,w,31,12,dark)
        face(0,.08,.04,w-.16,27,14,bronze)
        face(0,.14,.04,w-.28,25,15,'#76959a')
        for k in [.2,.39,.76]:line((k,.04,18),(k+.42,.04,39),'#afc3b7',2)
        for x in (.12,w-.14):
            for z in range(17,41,6):oval(x,.06,z,1,1,'#fff7c3')
        bottle(.14,.18,14,jade)
        bottle(.41,.17,14,red)
    elif kind in ('basin','sink','tubs'):
        if kind=='sink':cabin('#648784',14,'#bbc6b7')
        for i in range(2 if kind=='tubs' else 1):
            x=.34+.6*i if kind=='tubs' else .55
            for z in range(16):oval(x,.46,z,8 if kind=='tubs' else 12,5,jade if z<12 else '#bdc3aa')
            oval(x,.46,16,12 if kind!='tubs' else 8,6,paper)
            oval(x,.46,17,9 if kind!='tubs' else 6,4,'#47616a')
            oval(x,.46,17,6 if kind!='tubs' else 4,2,'#789797')
        if kind!='tubs':
            line((.38,.09,15),(.38,.09,23),iron,2)
            line((.38,.09,23),(.38,.36,23),cream,2)
            if kind=='sink':bottle(1.24,.18,16,jade)
    elif kind in ('fridge','meds','aisle','oil','fabric'):
        height={'fridge':40,'meds':36,'aisle':23,'oil':25,'fabric':26}[kind]
        clean=kind in ('fridge','meds')
        cabin('#63837c' if clean else wood,height,'#ccd3bc' if clean else edge)
        for z in range(3,height-5,9):
            face(0,.04,h,w-.08,8,z,'#243e46' if clean else '#3b302d')
            for i in range(int(w*5)-1):
                x=.1+i*.2
                color=rng.choice([red,'#e08b42',jade,'#a3beb1',paper,'#6990a3'])
                if kind=='meds':
                    face(0,x,h,.17,6,z,cream)
                    face(0,x,h,.17,2,z+2,color)
                elif kind=='oil':bottle(x,h-.08,z,'#df9730')
                elif kind=='fabric':
                    face(0,x,h,.18,7,z,color)
                    face(0,x,h,.13,1,z+5,cream)
                else: face(0,x,h,.16,rng.randint(4,7),z,color)
            face(0,0,h,w,1,z-1,'#b7b7a1')
        if kind=='meds':
            face(0,w*.5-.28,h,.56,10,26,'#175c4a')
            face(0,w*.5-.15,h,.3,2,30,'#b2ffc6')
            face(0,w*.5-.04,h,.08,8,27,'#b2ffc6')
        if kind=='fridge':
            face(0,.04,h,w-.08,4,36,'#9ff4df')
            face(0,w*.5,h,.06,34,2,'#9da7aa')
            line((.35,h,9),(.6,h,31),'#829ca4')
            glow(w*.5,h,35,24,23,'#81ffc8',.55)
        if kind=='fabric':
            for i,c in enumerate((red,'#aea589',jade)):
                box(.15+i*.56,.14,.51,.44,4,c,z=height+2)
                xy(.24+i*.56,.16,.055,.44,height+6,cream)
    elif kind in ('files','wardrobe','box','counter','till','case','radio','piano'):
        ht={'wardrobe':38,'files':31,'box':16,'piano':28}.get(kind,15)
        cabin('#78878a' if kind=='files' else wood,ht)
        if kind=='box':
            for k in (.18,.91):
                xy(k,0,.07,h,18,'#e6b874')
                face(0,k,h,.07,16,1,'#6f4731')
            face(0,.44,h,.35,4,9,paper)
        elif kind=='wardrobe':
            for x in (.05,.82):
                face(0,x,h,.69,33,3,'#503530')
                face(0,x+.04,h,.61,30,5,'#905d40')
            face(0,.61,h,.34,2,17,bronze)
        elif kind=='case':
            box(.05,.05,w-.1,h-.1,7,'#87aca3','#416368','#264554',17)
            for i in range(5):
                oval(.24+i*.33,.39,24,3,2,dark)
                oval(.24+i*.33,.39,25,2,1,paper)
            line((0,h,24),(w,h,24),cream)
        elif kind=='piano':
            box(.04,0,w-.08,.44,10,'#654440',z=30)
            face(0,0,h,w,21,5,'#483031')
            box(.05,.53,w-.1,.35,4,dark,z=21)
            for i in range(18):
                xy(.07+.1*i,.52,.077,.33,25,paper)
                if i%7 not in (2,6):xy(.125+.1*i,.53,.068,.18,26,dark)
            face(0,.74,.48,.52,8,28,paper)
        else:
            for z in range(3,ht-4,7):drawer(.05,h,w-.1,z,'#6b7778' if kind=='files' else '#79462e')
            if kind=='till':
                box(.34,.16,.68,.56,6,'#c9b99b',z=17)
                face(0,.46,.72,.4,3,19,dark)
                box(.48,.18,.49,.12,5,dark,z=23)
                face(0,.52,.31,.4,2,25,'#61f1ac')
            if kind=='radio':
                box(.17,.13,.91,.35,11,iron,z=17)
                for k in range(5):face(0,.24,.48,.35,1,18+k*2,dark)
                face(0,.72,.48,.28,4,22,'#f0ab56')
                line((.76,.27,28),(.44,.27,40),dark)
            if kind=='counter':paper_stack(.37,.16,17);bottle(1.46,.14,17,jade)
    elif kind in ('bench','loom','desk','tea','map','scale'):
        height=9 if kind=='tea' else 15
        legs(height)
        box(0,0,w,h,3,edge,z=height)
        top=height+3
        if kind=='scale':
            box(.27,.11,.7,.52,6,jade,z=top)
            oval(.55,.38,top+8,9,4,cream)
            dial(.72,.64,top+6,4)
        if kind=='tea':
            oval(.48,.38,top+2,6,4,'#814331')
            oval(.48,.38,top+6,4,2,bronze)
            for x in (.84,1.1):oval(x,.5,top+2,3,2,paper)
        if kind=='loom':
            box(.33,.16,.96,.42,2,dark,z=top)
            box(.89,.23,.33,.28,10,dark,z=top+2)
            box(.42,.22,.72,.25,4,iron,z=top+10)
            line((.45,.33,top+12),(.45,.33,top+2),dark)
            dial(1.18,.43,top+9,3)
            face(0,.12,h,.46,10,top-10,jade)
        if kind in ('desk','map','bench'):
            if kind=='map':
                xy(.19,.11,1.26,.58,top,paper)
                for i in range(4):line((.31+i*.28,.12,top),(.48+i*.26,.68,top),'#799279')
            else:paper_stack(.24,.34,top)
            if kind=='bench':
                for i in range(4):line((.86+i*.17,.15,top),(1+i*.17,.68,top),dark,2)
            line((w-.23,.17,top),(w-.23,.17,top+16),dark,2)
            line((w-.23,.17,top+16),(w-.51,.31,top+18),iron,2)
            oval(w-.51,.31,top+17,6,3,jade)
            oval(w-.51,.31,top+15,5,1,'#ffe3a1')
            glow(w-.51,.31,top+12,18,18,'#ffaf55',.63)
    elif kind=='tools':
        cabin(red,15,iron)
        face(0,0,.11,w,24,15,'#3e4851')
        for i in range(8):
            a=.16+i*.22
            line((a,.14,34),(a,.14,20+i%3*3),cream,2)
            oval(a,.14,34,2,2,iron)
            face(0,a-.04,.14,.08,6,21+i%3*3,red)
        for z in (3,9):drawer(.12,h,w-.22,z,red)
    elif kind=='lift':
        box(0,0,w,h,5,iron)
        for y in (.12,.96):
            box(.08,y,w-.16,.19,3,red,z=5)
            for i in range(6):xy(.21+i*.4,y,.12,.19,8,'#f6b438')
        for x in (.56,2.08):
            u,v=p.P(x,.6,16)
            p.d.ellipse((u-9,v-10,u+9,v+10),dark)
            p.d.ellipse((u-6,v-7,u+6,v+7),iron)
            p.d.ellipse((u-4,v-5,u+4,v+5),dark)
        line((.53,.6,16),(1.3,.6,27),red,4)
        line((1.27,.6,27),(1.85,.6,31),red,5)
        line((2.08,.6,16),(1.67,.6,37),iron,3)
        line((1.68,.4,37),(1.65,.84,37),dark,3)
        box(.64,.4,.72,.35,4,dark,z=28)
        oval(1.7,.67,34,4,3,cream)
    elif kind=='wheels':
        for x,n in ((.33,4),(.96,2)):
            for i in range(n):
                oval(x,.39,i*5+4,10,6,'#171d24')
                oval(x,.39,i*5+6,10,5,'#41464a')
                oval(x,.39,i*5+6,5,3,'#161f27')
    elif kind=='sacks':
        for x,y,z in ((.33,.27,0),(.98,.28,0),(.61,.67,0),(.74,.52,10)):
            for j in range(10):
                oval(x,y,z+j,12-j//5,5,'#8b6447' if j<3 else '#c9a16c')
            oval(x,y,z+10,10,4,paper)
            line((x-.23,y,z+11),(x+.23,y,z+11),'#ad5035',2)
    elif kind=='clock':
        cabin('#663926',42,bronze)
        face(0,.14,h,.52,26,5,'#3a2829')
        line((.39,h,28),(.39,h,12),bronze,2)
        oval(.39,h,11,4,4,bronze)
        dial(.39,h,35,8)
    elif kind=='sofa':
        box(0,0,w,h,9,'#57383b')
        box(0,0,w,.22,16,'#b6694b','#884740','#573536',7)
        for x in (.16,1.07):box(x,.21,.88,.63,5,'#b26955',z=8)
        for x in (0,w-.15):box(x,.15,.15,.75,16,'#944b42')
        box(.33,.12,.4,.26,7,paper,z=12)
    elif kind in ('cot','bunk'):
        legs(8)
        for z in ([8,30] if kind=='bunk' else [8]):
            box(0,0,w,h,4,'#d0d5ba',z=z)
            box(.12,.17,.38,.81,3,cream,z=z+4)
            box(.78,0,w-.8,h,2,'#488588' if z==8 else '#949060',z=z+4)
            for x in (.06,w-.09):
                for y in (.06,h-.09):box(x,y,.07,.07,z+10,iron)
                line((x,.06,z+10),(x,h-.04,z+10),iron,2)
    elif kind in ('screen','divider'):
        box(0,0,w,h,25,'#c1996e')
        for z in (3,14,24):box(0,0,w,h,2,'#734730',z=z)
        for i in range(6):box(i*(w-.08)/5,i*(h-.08)/5,.08,.08,26,'#594036')
    elif kind=='plant':
        box(.09,.12,.44,.42,10,'#a45d43')
        oval(.32,.33,11,8,4,'#653932')
        for j in range(17):
            x,y,z=rng.random()*.67,rng.random()*.67,rng.randint(14,32)
            line((.34,.33,11),(x,y,z),'#435634')
            oval(x,y,z,4,3,rng.choice(['#416a41','#799653','#2c5944']))
    else:borough_fixture(p,kind,w,h)

def borough_fixture(p,kind,w,h):
    """Native-pixel props for the lane houses, school, customs house and pier."""
    box,face,line,xy,oval=p.box,p.face,p.line,p.xy,p.ellipse
    rng=Random(kind)
    dark,wood,cream,edge,iron,teal,red='#1a2830','#9e6e49','#f0dcaf','#dbab6b','#75838a','#418583','#9a3f36'
    def stand(ht,col=wood):
        for x in (.04,w-.14):
            for y in (.03,h-.14):box(x,y,.1,.1,ht,dark)
        box(0,0,w,h,3,col,z=ht)
    def drawer(ht):
        box(0,0,w,h,ht,wood)
        box(-.03,-.03,w+.06,h+.06,2,edge,z=ht)
        for a in (.06,w/2+.02):
            face(0,a,h,w/2-.1,ht-4,2,'#674c39')
            face(0,a+.15,h,w/2-.4,2,ht-5,edge)
    if kind=='pupil':
        for x in (.05,.89):
            box(x,.75,.56,.31,8,'#b08a4e')
        stand(13)
        for x,c in [(.16,cream),(.84,'#749296')]:
            xy(x,.14,.44,.39,16,c)
            line((x+.1,.31,17),(x+.39,.31,17),iron)
            line((x+.1,.42,17),(x+.39,.42,17),iron)
    elif kind=='board':
        box(.1,.12,w-.2,.21,36,wood)
        face(0,.2,.34,w-.4,23,11,'#194c43')
        p.sign(0,.3,.35,15,53,16,'武汉 · 早', '#194c43','#eadfb5',10)
        box(.08,.28,w-.16,.13,2,edge,z=10)
        box(1.61,.28,.31,.12,3,dark,z=12)
    elif kind=='games':
        stand(14)
        xy(.11,.14,w-.22,h-.28,17,'#38685a')
        for k in range(8):
            for y in (.21,.96):box(.34+.11*k,y,.09,.13,2,cream,z=17)
        for x,y,c in [(.61,.47,red),(.78,.53,teal),(.58,.7,teal),(.97,.68,red)]:
            box(x,y,.13,.14,2,cream,z=17)
            xy(x+.02,y+.04,.07,.06,19,c)
    elif kind=='gramophone':
        drawer(12)
        oval(.5,.32,16,9,4,dark)
        oval(.5,.32,16,3,1,cream)
        line((.82,.09,13),(.82,.09,29),edge,3)
        line((.82,.09,28),(.52,.32,31),edge,4)
        for j in range(7):oval(.52-j*.043,.32+j*.025,31+j*.33,3+j,4+j,'#c58f44')
        oval(.24,.47,33,9,10,'#704331')
        oval(.25,.47,33,7,8,'#46292c')
    elif kind=='pantry':
        drawer(25)
        for k in range(3):
            face(0,.07,h,w-.14,6,3+7*k,dark)
            for j in range(9):
                face(0,.12+j*.17,h,.14,5,3+7*k,rng.choice([red,teal,cream,'#e6ab57']))
        for x in (.24,.63,1.12,1.5):
            box(x-.1,.2,.22,.28,6,'#927056',z=27)
            box(x-.14,.19,.28,.31,2,red,z=33)
    elif kind=='tickets':
        drawer(15)
        for x in (0,.74,1.45,2.12):box(x,.35,.06,.1,22,'#3b565a',z=17)
        for z in (22,37):box(0,.35,w,.1,1,'#608685',z=z)
        p.sign(0,.41,.45,32,33,12,'售 票',teal,cream,9)
        box(.87,.17,.46,.34,6,dark,z=17)
        face(0,.93,.51,.34,3,19,'#88dbab')
    elif kind=='seats':
        for x in (.21,w-.27):box(x,.1,.1,.59,11,iron)
        box(0,.34,w,.19,2,dark,z=8)
        for i in range(4):
            x=.02+i*.66
            box(x,.08,.59,.6,3,teal,z=10)
            box(x,.02,.59,.13,14,'#488183',z=10)
            face(0,x+.16,.15,.27,2,19,'#24434d')
    elif kind=='luggage':
        for x,y,l,d,ht,col in [(0,.03,.77,.52,20,'#8b4d3a'),(.83,.2,.44,.52,15,teal),(.14,.63,.64,.29,11,'#a47747')]:
            box(x,y,l,d,ht,col)
            for dx in [.08,l-.13]:
                face(0,x+dx,y+d,.052,ht,0,edge)
                xy(x+dx,y,.052,d,ht,edge)
            box(x+l/2-.1,y+.13,.21,.06,3,dark,z=ht)
            face(0,x+.21,y+d,.14,3,ht-6,cream)
    elif kind=='reel':
        for z in range(22):
            cap=z<3 or z>18
            oval(.6,.6,z,19 if cap else 14,9 if cap else 6,wood if cap else (dark if z%3==0 else '#384247'))
        oval(.6,.6,22,19,9,edge)
        oval(.6,.6,23,6,3,dark)
        for x,y in [(.26,.5),(.58,.83),(.88,.63),(.5,.3)]:oval(x,y,23,2,1,'#55392c')
    elif kind=='ice':
        box(0,0,w,h,18,'#66999d')
        box(-.02,-.02,w+.04,h+.04,2,'#b0d4ce',z=18)
        for x in (.05,.72):
            xy(x,.04,.54,.65,20,'#376673')
            line((x+.12,.17,20),(x+.23,.62,20),'#89b6b8')
        face(0,.1,h,w-.2,2,10,cream)
    elif kind=='catch':
        stand(11,teal)
        xy(.07,.06,w-.14,h-.12,14,'#8cb5bb')
        for j in range(5):
            a=.26+j*.34
            oval(a,.38,15,6,3,'#376076')
            oval(a,.38,16,5,2,'#c5cebf')
            line((a,.55,16),(a+.02,.73,16),'#3b5363',2)
            oval(a,.34,17,1,1,dark)
    elif kind=='cargo':
        box(0,0,w,h,23,'#a77b50')
        for k in range(5):
            face(0,0,h,w,1,k*5,'#47392f')
            face(1,0,w,h,1,k*5,'#47392f')
        for x in (.14,w-.22):
            xy(x,0,.13,h,23,iron)
            face(0,x,h,.13,23,0,dark)
        face(0,.52,h,.79,9,9,cream)
        for x in (.74,1.05):
            line((x,h,10),(x,h,16),dark);line((x-.09,h,13),(x,h,16),dark);line((x+.09,h,13),(x,h,16),dark)
    elif kind=='stamp':
        drawer(15)
        box(.25,.11,.52,.47,3,'#e7ce9b',z=17)
        box(.94,.19,.29,.29,2,red,z=17)
        oval(1.37,.31,18,4,2,red)
        box(1.3,.24,.12,.12,6,dark,z=18)
        oval(1.36,.3,24,3,2,'#3a3230')
        for y in [.22,.29,.36]:xy(.3,y,.37,.04,20,iron)
    elif kind=='gears':
        for x in (.16,1.88):
            box(x,0,.15,h,4,dark);box(x,.32,.15,.18,32,iron,z=3)
        for z in (10,30):box(0,.32,w,.14,3,iron,z=z)
        for x,z,r,c in [(.62,17,12,edge),(1.48,23,10,'#b47b3c')]:
            import math
            u,v=p.P(x,.56,z)
            for j in range(14):
                dx,dy=math.cos(j*math.pi/7),math.sin(j*math.pi/7)
                p.d.line((u+dx*(r-2),v+dy*(r-2),u+dx*(r+2),v+dy*(r+2)),c,2)
            p.d.ellipse((u-r,v-r,u+r,v+r),dark,c,2)
            for j in range(6):
                p.d.line((u,v,u+r*math.cos(j*math.pi/3),v+r*math.sin(j*math.pi/3)),c,2)
            oval(x,.56,z,3,3,wood)
    elif kind=='bell':
        for x in (.06,1.13):box(x,.36,.1,.2,36,wood)
        box(0,.36,w,.2,3,edge,z=36)
        for z in range(8,34):
            rad=8+round((32-z)**2/95)
            oval(.61,.48,z,rad,rad//2,edge if z in (10,20,26,28) else '#ad6c37')
        oval(.61,.48,34,4,2,'#dbac58')
    elif kind=='locker':
        box(0,0,w,h,37,iron)
        for x in (.06,.56,1.06):
            face(0,x,h,.43,34,1,'#293740')
            face(0,x+.04,h,.35,32,2,'#5b727b')
            for z in [27,29,31]:face(0,x+.09,h,.24,1,z,dark)
            face(0,x+.08,h,.07,6,13,edge)
    else:raise ValueError(kind)
