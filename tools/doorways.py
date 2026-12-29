"""Store-specific door leaves. The wall plane and the atlas share one anchor.

Draw each elevation facing the street, then project it one column at a time.
The pocket/folding doors park in the jambs, never on a walkable pavement tile.
"""
from PIL import Image, ImageDraw, ImageColor

HALF = .85
WIDTH = 2 * round(24 * HALF) + 1
HEIGHT = 48
CELL = (48, 70)
ORIGIN = (24, 59)
# Each address has a public entrance and a separate service entrance.
# Mechanism, painted surface, reflected edge, light behind the glazing.
TYPES = {
    'noodle': (('lattice','#943725','#f5b264','#fab765'), ('vent','#3e6658','#b8b78c','#ffd790')),
    'rice': (('plank','#88502e','#d7a166','#eac888'), ('brace','#694936','#b3814e','#efe0ae')),
    'garage': (('roll','#526474','#b9c7bf','#e9a849'), ('rivet','#4e5350','#a6aba5','#f6bb67')),
    'market': (('glass','#16837e','#93f2ce','#8bd3cd'), ('cold','#557979','#b4d4cd','#b7e5ce')),
    'river': (('fan','#754035','#e6ba77','#ffd482'), ('goods','#584852','#ac887d','#f4b882')),
    'pharmacy': (('frost','#368366','#cdf2d4','#a8dcbd'), ('clinic','#699c8d','#d3ead7','#b7f7ce')),
    'barber': (('salon','#702e3c','#edc18f','#f29b70'), ('ribbed','#744b45','#c18b73','#ffbc89')),
    'clock': (('brass','#583a2e','#ddb26b','#f5bc6b'), ('safe','#394754','#959f99','#edbd7b')),
    'home': (('stud','#7f3225','#dc9150','#ff9f4e'), ('shoji','#594c3c','#c1925c','#ecc984')),
    'court': (('moongate','#713026','#dca253','#f9ba65'),('brace','#795445','#dd975b','#efa268')),
    'grocer': (('ad','#257672','#def2bc','#80dbd4'),('vent','#526c71','#91b1ad','#b3ca94')),
    'school': (('academy','#815839','#f2ecbd','#ffd294'),('shoji','#5b726e','#d1cba6','#ffca7e')),
    'attic': (('grille','#314d46','#a9c4ac','#e29261'),('ribbed','#654541','#bc9784','#daa879')),
    'customs': (('portico','#66412d','#f5c173','#efa555'),('safe','#435964','#9caa98','#f8e1a5')),
    'ferry': (('ferry','#275879','#b0ded5','#96cbd8'),('rivet','#335762','#ccca89','#6eb7be')),
    'fish': (('slats','#446f71','#ceb88a','#fbb17a'),('cold','#6d8389','#d2e3e4','#a8cac8')),
    'kiln': (('brace','#723b2b','#bb7a43','#ff9745'),('goods','#63534a','#e8ae87','#fa9255')),
    'studio': (('grille','#44304a','#d5ad8c','#ff9466'),('shoji','#574357','#95698a','#ec8e8d')),
    'opera': (('fan','#982c29','#ffe399','#ffa94d'),('academy','#783637','#eac985','#ee9070')),
    'bakery': (('lattice','#a55b2e','#fadc8c','#ffc18f'),('cold','#5c593c','#aab286','#ce9a60')),
    'press': (('ribbed','#474749','#ba9683','#e69969'),('roll','#283e4a','#9badb8','#ffc47d')),
    'signal': (('ferry','#2d5060','#aee3e1','#73cfe1'),('vent','#3f6471','#b6b98e','#feef8a')),
    'bath': (('frost','#386275','#c7e1ee','#88d5fc'),('slats','#326675','#f9c884','#ffc991')),
    'garden': (('glass','#597546','#d5eb96','#e5f4d1'),('ad','#584238','#b2d3aa','#d7b577')),
    'post': (('portico','#285339','#f1d685','#e29156'),('goods','#39755c','#ddc486','#fdecc5')),
    'cinema': (('brass','#723454','#eccda8','#ff9492'),('safe','#522b46','#bb97a6','#bf839d')),
    'clinic': (('clinic','#4d9986','#def6c8','#c4f3f2'),('frost','#2a695b','#abe7d7','#c5deff')),
    'yard': (('cargo','#33516d','#d49236','#ffcc7a'),('rivet','#39495e','#a7bacb','#ceb78d')),
    'wharf': (('cargo','#833e2a','#d89643','#fada71'),('goods','#464f53','#ddaa6f','#f6d18c')),
}
INK='#151e25'

def shade(c,n):
    return tuple(max(0,min(255,v+n)) for v in (ImageColor.getrgb(c) if isinstance(c,str) else c))

def paint(style, state, low):
    kind,base,edge,light=style
    im=Image.new('RGBA',(WIDTH,HEIGHT))
    g=ImageDraw.Draw(im)
    # Coordinates below are in a flat 41 x 48 elevation, top to bottom.
    def rect(x,y,x1,y1,c):
        g.rectangle((x,y,x1,y1),fill=c)
    def line(x,y,x1,y1,c):
        g.line((x,y,x1,y1),fill=c)
    def glass(x,y,x1,y1,colour):
        rect(x-1,y-1,x1+1,y1+1,INK)
        rect(x,y,x1,y1,colour)
        line(x,y,x1,y,shade(colour,19))
        line(x+1,y+9,x+6,y+1,shade(colour,30))
        line(x+2,y+12,x+8,y+2,shade(colour,17))
        line(x,y1,x1,y1,edge)
    def handle(x,y):
        rect(x,y,x+2,y+6,INK)
        line(x,y,x,y+5,edge)
        line(x+1,y+1,x+1,y+4,shade(edge,-37))
    def cross(x,y):
        rect(x-4,y-1,x+4,y+1,'#e1f5df')
        rect(x-1,y-4,x+1,y+4,'#e1f5df')
    timber=kind in ('stud','brace','plank','shoji','lattice','fan','brass','salon')
    roll=kind in ('roll','goods')
    # Stone / steel jambs and wear marks between the foot plates.
    for x in (0,38):
        rect(x,0,x+2,47,INK)
        rect(x+1,1,x+2,46,base)
        line(x+1,2,x+1,42,edge)
        rect(x,42,x+2,47,shade(base,-13))
        line(x,43,x+2,43,edge)
    rect(0,0,40,2,INK)
    rect(1,0,39,1,base)
    line(2,1,38,1,edge)
    if state==1:
        rect(3,3,37,47,shade(base,-29))
        rect(4,3,36,45,base)
        if kind in ('moongate','academy','portico','grille'):
            for x in (5,22):
                rect(x,6,x+13,31,shade(base,-24))
                rect(x+1,7,x+12,30,shade(base,16))
                rect(x,33,x+13,42,shade(base,-23))
                rect(x+1,34,x+12,41,shade(base,9))
                if kind=='academy':
                    glass(x+2,8,x+11,20,'#3d545c')
                    line(x+6,7,x+6,20,edge)
                    line(x+2,14,x+11,14,edge)
                    rect(x+2,23,x+10,26,edge)
                elif kind=='grille':
                    rect(x+1,7,x+12,30,'#25343b')
                    for k in range(3):
                        for t in (0,6):
                            a,b=x+1+t,8+k*7
                            g.polygon([(a,b+4),(a+3,b),(a+5,b+4),(a+3,b+8)],outline=shade(edge,-33))
                elif kind=='portico':
                    glass(x+2,7,x+11,28,'#253b46')
                    for a in (3,9):line(x+a,6,x+a,29,edge)
                    for y in (10,17,24):g.polygon([(x+3,y),(x+6,y-3),(x+9,y),(x+6,y+3)],outline=light)
                else:
                    for j in range(2):
                        for y in [9,13,27]:rect(x+2+j*8,y,x+3+j*8,y+1,edge)
            if kind=='moongate':
                g.ellipse((8,8,32,32),outline=edge,width=2)
                for x in (15,25):
                    g.ellipse((x-3,16,x+3,22),fill=INK,outline=light)
                    g.ellipse((x-2,19,x+2,25),outline=light)
            else:
                for x in (15,22):handle(x,23)
            line(20,3,20,46,INK)
        elif kind in ('ad','ferry'):
            for x in (4,21):
                glass(x+1,5,x+14,34,'#316372' if kind=='ferry' else '#7c9b93')
                if kind=='ferry':
                    g.ellipse((x+2,8,x+13,19),fill='#15404d',outline=edge,width=2)
                    line(x+4,15,x+8,11,light)
                    rect(x,30,x+15,31,edge)
                else:
                    rect(x+2,10,x+12,19,'#a44632')
                    line(x+3,12,x+10,12,edge);line(x+4,15,x+11,15,light)
                    rect(x+2,30,x+12,32,base)
                for y in (37,39,41):line(x+1,y,x+14,y,shade(base,20))
            for x in (15,22):handle(x,23)
            line(20,3,20,46,INK)
        elif kind=='cargo':
            for x in (4,21):
                for k in range(4):line(x+2+k*4,3,x+2+k*4,44,shade(base,-26),)
                line(x,7,x+15,40,edge);line(x+15,7,x,40,edge)
                for y in (6,40):rect(x,y,x+15,y+2,shade(base,-24))
                line(x+10,4,x+10,42,'#c5bfb2')
            rect(14,23,26,25,INK)
            rect(18,23,22,28,light)
        elif kind=='slats':
            for j in range(10):
                y=4+4*j
                rect(4,y,36,y+1,shade(base,16))
                line(4,y+3,36,y+3,shade(base,-18))
            for x in (6,31):rect(x,4,x+2,44,shade(base,-28))
            g.ellipse((11,13,29,29),fill='#22485a',outline=edge)
            g.ellipse((14,18,23,23),fill=edge)
            g.polygon([(22,21),(25,18),(25,24)],edge)
            g.point((16,20),INK)
        elif roll:
            for y in range(4,44,4):
                rect(3,y,37,y+1,shade(base,20))
                line(3,y+3,37,y+3,shade(base,-27))
                line(5,y,12+y%6,y,shade(edge,-35))
            rect(3,39,37,44,INK)
            for x in range(4,34,7):
                g.polygon([(x,43),(x+3,40),(x+6,40),(x+3,43)],light)
            rect(17,31,23,34,INK)
            line(18,32,22,32,edge)
            if kind=='goods':
                rect(9,12,31,23,shade(base,-26))
                for x in (14,24):
                    line(x,20,x+3,16,edge);line(x+3,16,x+6,20,edge);line(x+3,16,x+3,22,edge)
        elif timber:
            for x in range(5,37,4):
                line(x,4,x,44,shade(base,-17))
                line(x+1,9+x%7,x+1,29+x%8,shade(base,15))
            for a in (4,21):
                rect(a,32,a+15,43,shade(base,-30))
                rect(a+1,33,a+14,42,shade(base,8))
                rect(a+2,34,a+13,41,base)
                line(a+2,41,a+13,41,shade(base,-15))
                if kind in ('lattice','shoji','brass','fan','salon'):
                    glass(a+2,7,a+13,28,shade(light,-49) if kind in ('lattice','shoji') else '#354653')
                    if kind in ('lattice','shoji'):
                        for dx in [5,9]:line(a+dx,7,a+dx,28,shade(base,-33))
                        for y in (11,16,21,26):line(a+2,y,a+13,y,shade(base,-30))
                    elif kind=='brass':
                        for dx in (4,10):line(a+dx,8,a+dx,26,edge)
                        g.polygon([(a+7,11),(a+12,17),(a+7,24),(a+2,17)],outline=edge)
                    elif kind=='salon':
                        g.arc((a+1,4,a+14,18),180,359,edge,2)
                        line(a+1,21,a+14,21,'#ebc8a1')
                        line(a+1,22,a+14,22,'#b45043')
                if kind in ('brace','plank'):
                    for y in [8,28,40]:
                        rect(a,y,a+15,y+2,shade(base,-34))
                        for dx in [2,13]:g.point((a+dx,y+1),edge)
                    line(a+1,27,a+13,11,edge)
                    line(a+2,27,a+14,11,shade(base,-30))
                if kind=='stud':
                    for x in (a+3,a+8,a+12):
                        for y in (9,14,29,36):rect(x,y,x+1,y+1,edge)
            if kind=='fan':
                g.pieslice((6,3,34,27),180,360,fill='#ac7041',outline=edge)
                for x,y in [(8,12),(11,7),(16,4),(24,4),(29,7),(32,12)]:line(20,15,x,y,INK)
                line(6,16,34,16,edge)
            line(20,3,20,46,INK)
            if kind in ('stud','plank','brace'):
                for x in (15,25):
                    g.ellipse((x-2,20,x+2,24),fill=INK,outline=edge)
                    g.ellipse((x-2,22,x+2,27),outline=light)
            else:
                for x in (16,22):handle(x,23)
        elif kind in ('glass','frost'):
            for a in (4,21):
                glass(a+1,5,a+14,40,'#365865' if kind=='glass' else '#709d90')
                rect(a,24,a+15,27,base)
                line(a,26,a+15,26,edge)
                if kind=='glass':line(a,27,a+15,27,'#f6a147')
                else:cross(a+8,16)
            line(20,3,20,46,INK)
            for x in (16,22):handle(x,21)
        else:
            rect(5,5,35,41,shade(base,-12))
            rect(6,6,34,40,base)
            if kind in ('rivet','safe'):
                for x in [7,32]:
                    for y in range(7,41,8):rect(x,y,x+1,y+1,edge)
                rect(11,10,29,19,INK)
                for x in range(13,30,4):line(x,11,x,18,edge)
                if kind=='safe':
                    for y in [6,34]:rect(3,y,37,y+3,shade(base,21))
                else:line(10,38,31,23,shade(base,29))
            elif kind in ('vent','ribbed'):
                glass(10,8,30,22,'#43554e')
                for j in range(29,39,3):
                    rect(11,j,29,j+1,shade(base,-31))
                    line(11,j,29,j,shade(base,30))
                for x in range(13,30,5):line(x,8,x,21,shade(base,-29))
            elif kind=='clinic':
                glass(10,7,30,23,'#3c6a62')
                cross(20,15)
                rect(6,30,34,32,edge)
            elif kind=='cold':
                rect(7,7,33,40,shade(edge,-39))
                line(12,11,12,36,edge)
                line(29,11,29,36,edge)
                rect(15,13,25,18,base)
            handle(29,24)
            line(24,26,30,26,edge)
        line(4,45,36,45,shade(base,-24))
        line(3,46,37,46,INK)
    elif state==0:
        # All open leaves fit within the jamb, not in the pavement.
        if roll:
            for y in (2,4):line(2,y,38,y,shade(base,13))
            line(3,5,37,5,INK)
            for x in range(3,36,7):line(x,5,x+3,5,light)
        else:
            for x in (2,36):
                rect(x,2,x+2,46,shade(base,-24))
                line(x,3,x,40,base)
                for y in (7,30,41):line(x,y,x+2,y,edge)
                if kind in ('glass','frost','salon'):
                    for y in (20,22,24):line(x,y,x+2,y,light)
            if kind=='lattice':
                for x in range(5,36,8):
                    rect(x,2,x+6,6+(x//8)%2,base)
                    line(x+2,4,x+4,4,edge)
            elif kind=='fan':
                g.pieslice((8,2,32,11),180,360,fill='#bc783e',outline=edge)
            elif kind=='brass':line(3,3,37,3,edge)
            elif kind=='stud':
                for x in [3,37]:
                    for y in range(5,41,5):g.point((x,y),light)
    else:
        # Missing leaf, snapped latch, splintered corners. Keep passage clear.
        for x,s in ((2,1),(38,-1)):
            for y in [9,26,39]:
                line(x,y,x+s*(2+y%3),y-2,shade(edge,-21))
                line(x,y+1,x+s*2,y,shade(base,-25))
        for j in (4,6,27,31):rect(j,45,j+2,46,shade(base,-9))
        line(0,0,11,3,INK)
        if roll:line(25,3,40,1,edge)
    if low:
        # From the far side of a wall the wall and leaf are cut together.
        # Nothing should extend above the cut and draw over the actor's torso.
        rect(0,0,40,36,(0,0,0,0))
        for x in (0,37):
            rect(x,35,x+3,37,edge)
            line(x,38,x+3,38,INK)
        if state==1:
            rect(3,37,37,38,shade(edge,-7))
            line(3,39,37,39,shade(base,-28))
            rect(18,37,22,40,INK)
            line(18,37,22,37,edge)
    return im

def bake(block,out):
    atlas=Image.new('RGBA',(CELL[0]*6,CELL[1]*len(block)*2))
    for i,house in enumerate(block):
        for side,style in enumerate(TYPES[house[0]]):
            for low in range(2):
                for state in range(3):
                    flat=paint(style,state,low)
                    x=(3*low+state)*CELL[0]+ORIGIN[0]-WIDTH//2
                    y=(2*i+side)*CELL[1]+ORIGIN[1]-HEIGHT
                    for col in range(WIDTH):
                        atlas.paste(flat.crop((col,0,col+1,HEIGHT)),(x+col,y+(col-WIDTH//2)//2))
    atlas.save(out/'doors.png')
    return dict(cell=CELL,pivot=ORIGIN,half=HALF,rows=[s[0] for s in block])

def reveal(entry,objects,offsets,out):
    """Bake the actual ground-floor tiles and furnishings behind the opening.
    Only the leaf moves at run time. The aperture uses bake()'s column rounding.
    """
    name=entry['id']
    front='house' if name=='noodle' else 'ext_'+name
    floor='inside0' if name=='noodle' else 'room_'+name+'0'
    dx,dy=entry['doors'][0]
    def local(key,x,y):
        u,v=offsets[key]
        return round(24*((x-dx)-(y-dy)))+u,round(12*((x-dx)+(y-dy)))+v
    def sprite(key):
        return Image.open(out/(key+'.png')).convert('RGBA')
    x,y=entry['rect'][:2]
    a,b=local(front,x,y)
    panel=sprite(front)
    room=Image.new('RGBA',panel.size,'#121c22')
    props=[('obj_'+key,x1,y1,w,h) for key,x1,y1,w,h,_ in entry['floors'][0]['props']]
    if name=='noodle':
        props.extend(('p'+str(i),x1,y1,w,h) for i,(z,_,x1,y1,w,h) in enumerate(objects) if z==1)
    layers=[(floor,x,y,0,0)]+sorted(props,key=lambda s:s[1]+s[2]+(s[3]+s[4])/2)
    for key,x1,y1,w,h in layers:
        u,v=local(key,x1,y1)
        room.alpha_composite(sprite(key),(u-a,v-b))
    # Looking across a cut wall from the street, keep the same furniture in
    # deep shadow. Clip to the floor so no tall wall can hide a passer-by.
    w,h=entry['rect'][2:]
    ox,oy=offsets[front]
    floor_mask=Image.new('L',panel.size)
    corners=[(24*(i-j)-ox,12*(i+j)-oy) for i,j in ((0,0),(w,0),(w,h),(0,h))]
    ImageDraw.Draw(floor_mask).polygon(corners,fill=255)
    shadow=Image.blend(Image.new('RGBA',panel.size,'#07131e'),room,.28)
    shadow.putalpha(floor_mask)
    region=floor_mask.getbbox()
    key='shadow_'+name
    offsets[key]=[ox+region[0],oy+region[1]]
    shadow.crop(region).save(out/(key+'.png'))
    # Recess falls into shadow at the lintel, with reflected light at the sill.
    for col in range(3-WIDTH//2,WIDTH//2-2):
        u,v=col-a,col//2-b
        for z in range(1,HEIGHT-2):
            t=.34+.45*(1-z/HEIGHT)
            if abs(col)>14:t*=.64
            color=room.getpixel((u,v-z))
            panel.putpixel((u,v-z),tuple(round(t*c+(1-t)*s) for c,s in zip(color,(13,22,29)))+(255,))
    panel.save(out/(front+'.png'))
