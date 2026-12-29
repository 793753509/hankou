"""Original shop elevations. The street builder projects each one at native pixel size."""
from functools import lru_cache
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFont

FONT = Path(__file__).resolve().parents[1] / 'game/art/han.ttf'
INK = '#13222c'
BONE = '#ffedbe'


def panel(w, h, paint=None):
    surface = Image.new('RGBA', (w, h), paint)
    return surface, ImageDraw.Draw(surface)


@lru_cache(None)
def typeface(size, weight):
    f = ImageFont.truetype(str(FONT), size)
    f.set_variation_by_axes([weight])
    return f


def letters(g, x, y, text, size, color, weight=700, gap=0):
    font = typeface(size, weight)
    for c in text:
        g.text((x, y), c, font=font, anchor='lt', fill=color)
        x += round(font.getlength(c)) + gap


def bowl(g, x, y):
    """Enamel bowl with a blue band, scallions, hanging noodles and two chopsticks."""
    g.ellipse((x-17,y-17,x+17,y+17), '#181a1e')
    g.ellipse((x-16,y-16,x+16,y+16), '#b33824', '#fed184', 2)
    g.ellipse((x-14,y-14,x+14,y+14), '#7a261f')
    for k in [-1, 2]:
        g.line([(x-4,y-6+k),(x+12,y-12+k)], '#ffbd5b', 1)
    for i in range(-4, 4, 3):
        g.line([(x+i,y-8),(x+i+1,y-5),(x+i,y),(x+i+2,y+2)], '#f9c664')
    g.rectangle((x-4,y+9,x+4,y+10), '#ffd985')
    g.pieslice((x-11,y-9,x+11,y+9), 0, 180, BONE)
    g.ellipse((x-11,y-3,x+11,y+2), '#ffefc2')
    g.ellipse((x-9,y-2,x+9,y+1), '#e08529')
    g.line([(x-10,y+3),(x-5,y+5),(x+5,y+5),(x+10,y+3)], '#215065', 2)
    for i,j in [(-6,-2),(4,0),(6,-1),(-2,0)]:
        g.rectangle((x+i,y+j,x+i+1,y+j+1),'#92b545')


# Three original brush characters. Stroke outlines taper independently at this size.
BRUSH = {
    '热': [
        [(0,5),(8,3),(9,4),(2,7)], [(4,1),(6,0),(5,14),(4,16),(1,13),(3,13)],
        [(0,10),(8,7),(6,9),(1,12)], [(10,4),(19,2),(20,3),(20,11),(22,13),(24,9),(24,15),(21,16),(18,14),(17,10),(18,4),(11,6)],
        [(12,0),(14,0),(13,8),(11,12),(7,16),(10,10)], [(9,7),(16,10),(16,12),(13,11)],
        [(4,17),(4,21),(1,24),(0,22)], [(8,17),(11,22),(8,23),(7,20)],
        [(13,17),(17,21),(15,23),(12,19)], [(19,16),(24,20),(24,23),(21,22)]],
    '干': [
        [(3,4),(15,1),(19,1),(21,3),(16,4),(6,6)],
        [(0,11),(14,8),(22,8),(24,10),(19,11),(14,11),(3,14)],
        [(10,4),(14,4),(13,19),(11,24),(10,21)]],
    '面': [
        [(0,3),(20,0),(24,2),(21,3),(3,5)], [(10,3),(13,3),(8,9),(6,9)],
        [(1,8),(4,9),(3,22),(2,24)], [(3,8),(20,6),(23,7),(22,21),(20,24),(18,21),(19,8),(3,10)],
        [(7,10),(9,9),(8,20),(7,21)], [(15,8),(17,8),(16,21),(15,20)],
        [(9,12),(15,11),(15,12),(9,13)], [(9,16),(16,15),(15,16),(9,17)],
        [(3,20),(19,19),(21,21),(4,22)]],
}


def noodle_house():
    # Oxidised copper end caps, inset timber and raised cream lettering.
    board,g=panel(182,37)
    g.rectangle((0,4,181,34),'#1d1820')
    g.rectangle((2,5,179,32),'#412328','#9d5930')
    rng=Random(107)
    for _ in range(90):
        x=rng.randrange(4,168)
        y=rng.randrange(6,32)
        g.line((x,y,min(177,x+rng.randint(3,33)),y),rng.choice(['#502728','#381d23','#5c2e29']))
    for y,c in [(3,'#ffbb67'),(4,'#a54a27'),(6,'#78402a'),(31,'#885333'),(33,'#df8a38')]:
        g.line((1,y,180,y),c)
    for x in [1,175]:
        g.rectangle((x,3,x+5,33),'#15383b')
        for y in [5,29]:
            g.rectangle((x+2,y,x+3,y+2),'#d99446')
        g.line((x+2,11,x+2,25),'#4a7361')
    bowl(g,26,18)
    for dx,dy,c in [(1,1,'#7c3921'),(0,0,'#ffe8ad')]:
        for x,y,letter in [(51,7,'热'),(84,7,'干'),(118,7,'面')]:
            for stroke in BRUSH[letter]:
                g.polygon([(x+i+dx+(23-j)//9,y+round(j*.92)+dy) for i,j in stroke],c)
    g.rounded_rectangle((151,6,166,30),radius=2,fill='#cb3923',outline='#f6a750')
    for i,c in enumerate('汉口'):
        letters(g,153,7+i*12,c,11,BONE,840)
    return board


def breakfast():
    board,g=panel(25,57)
    g.rounded_rectangle((0,0,24,56),radius=10,fill='#0c222b',outline='#1a3030',width=2)
    g.rounded_rectangle((1,1,22,54),radius=9,fill='#12363b',outline='#6ed5b0',width=1)
    g.arc((7,5,16,15),180,360,'#ff9960',2)
    g.line((5,10,18,10),'#ffd678')
    for i,c in enumerate('过早'):
        y=14+i*17
        letters(g,4,y+1,c,16,'#41978b',550)
        letters(g,4,y,c,16,'#bdffe0',550)
    g.line((9,50,14,50),'#fbb660',2)
    return board


def menu():
    board,g=panel(22,28,'#202029')
    g.rectangle((1,1,20,26),'#cbac72','#8c5f3b')
    g.rectangle((2,2,19,5),'#a03e29')
    for i in range(3):
        y=9+i*6
        g.ellipse((3,y-2,9,y+2),'#f8d696')
        g.ellipse((4,y-1,8,y+1),['#b7602a','#6d8836','#994129'][i])
        g.line((11,y-1,16,y-1),'#483229')
        g.line((11,y+1,14,y+1),'#825439')
        g.line((17,y,18,y),'#c04b32')
    return board


# The shop windows below the signs range from a locked garage to shelves
# behind glass. Keep the metal slats, fixtures and weathering on the facade.
def shutter(g, base, slat, top=23):
    g.rectangle((3,top,104,57),INK)
    g.rectangle((6,top,101,55),base)
    for y in range(top+1,56,3):
        g.line((6,y,101,y),slat)
    g.rectangle((6,top,101,top+3),'#16232e')
    g.rectangle((7,53,100,54),'#536069')
    g.rectangle((51,51,58,55),'#162432')
    g.line((52,51,56,51),'#758189')
    g.line((9,top+1,9,52),'#1e303c')


def glass(g, light, trim):
    g.rectangle((3,17,104,58),INK)
    for left in [7,30,55,79]:
        g.rectangle((left,22,left+20,52),'#21343c')
        g.rectangle((left,22,left+19,26),light)
        g.line((left,27,left+19,27),trim)
        g.line((left,28,left,50),'#70837c')
        g.line((left+10,28,left+1,46),'#2f4651')
        g.rectangle((left,50,left+20,53),trim)
    g.line((3,56,105,56),'#4e5956')


def grain():
    board,g=panel(108,59)
    shutter(g,'#344540','#43524e')
    # Sun-bleached enamel and sheaves of rice, with rust at the fasteners.
    g.rectangle((0,1,107,25),'#43362f')
    g.rounded_rectangle((1,1,106,22),2,'#be9d60','#65503c')
    g.rectangle((3,3,104,20),outline='#695b3c')
    g.ellipse((5,3,24,21),'#385243')
    for x,flip in [(12,-1),(16,1)]:
        g.line((x,16,x+2*flip,8),'#d0b361')
        for j in range(3):
            y=9+j*3
            g.ellipse((x-1+j%2,y-2,x+1+j%2,y),'#f4d589')
            g.line((x+2*flip,y+1,x+4*flip,y-1),'#d9a64b')
    letters(g,29,5,'汉口粮油',14,'#382f28',860,2)
    for x in (4,102):
        g.line((x,4,x,7),'#805130')
        g.point((x,4),'#422c24')
    for x,y in [(79,35),(88,42),(19,29)]:
        g.rectangle((x,y,x+6,y+8),'#847966')
        g.rectangle((x+1,y+1,x+5,y+2),'#934332')
        g.line((x+1,y+5,x+4,y+5),'#574f46')
    return board


def garage():
    board,g=panel(108,59)
    shutter(g,'#243043','#364454',21)
    g.polygon([(1,2),(103,2),(107,6),(107,19),(102,23),(1,23)],INK)
    g.polygon([(2,3),(102,3),(106,7),(106,18),(101,21),(2,21)],'#b86730')
    g.polygon([(9,2),(97,2),(89,21),(1,21)],'#1f384c')
    g.line((25,3,93,3),'#4e6875')
    # Condensed, forward slant on the repair lettering.
    word,draw=panel(53,15)
    letters(draw,0,0,'修车铺',15,'#ffd786',900,2)
    for row in range(15):
        board.alpha_composite(word.crop((0,row,53,row+1)),(32+(14-row)//4,5+row))
    for x in (85,91,97):
        g.polygon([(x,17),(x+5,6),(x+8,6),(x+3,17)],'#f1ae48')
    # A tire on the fascia and the spanner crossing its hub.
    g.ellipse((3,0,28,25),'#16222e','#b56a37',2)
    g.ellipse((7,4,24,21),'#1f2a39','#616875')
    g.line((9,19,21,7),'#edf0cd',3)
    g.ellipse((15,4,24,13),'#f0dfb5')
    g.polygon([(19,3),(25,2),(25,8),(21,10),(18,8)],'#1f2a39')
    g.ellipse((8,16,12,20),'#cebd92')
    g.point((10,18),INK)
    for x in (4,102):
        for y in range(27,54,8):
            g.polygon([(x-2,y+2),(x+2,y),(x+2,y+4),(x-2,y+6)],'#b27d3c')
    g.line((28,24,82,24),'#ad7040')
    g.line((39,24,77,24),'#ffd993')
    for x in (16,34):
        g.ellipse((x,35,x+14,49),outline='#65727a',width=2)
    g.line([(23,42),(28,35),(33,42),(23,42),(28,35),(37,35),(41,42)],'#758184')
    g.line((38,36,36,32),'#758184')
    return board


def market():
    board,g=panel(108,59)
    glass(g,'#497679','#277577')
    g.rectangle((0,1,107,23),'#163c45')
    g.rectangle((1,2,106,20),'#bfdfcc')
    g.rectangle((1,1,106,3),'#239489')
    g.line((1,19,106,19),'#ea8536',2)
    g.line((4,22,103,22),'#79f5d8')
    # A rising sun carried by a shopping bag.
    g.ellipse((7,5,15,13),'#f89632')
    g.polygon([(4,10),(10,13),(18,9),(17,17),(5,17)],'#06716d')
    letters(g,25,5,'便利店',13,'#164952',850,3)
    for y,c in [(7,'#0b776d'),(10,'#30948c'),(13,'#e77c32')]:
        g.line((78,y,106,y),c,2)
    # Cold cabinets, half-drawn blind and taped-up double doors.
    rng=Random(34)
    for left in (8,80):
        for y in [34,41,48]:
            for x in range(left,left+17,4):
                g.rectangle((x,y-rng.randint(2,5),x+2,y-1),
                            rng.choice(['#438795','#557471','#a97243','#793f40']))
            g.line((left,y,left+18,y),'#629594')
    g.rectangle((29,26,76,32),'#374754')
    for y in [27,30]: g.line((30,y,75,y),'#617279')
    g.line((47,37,47,44),'#afbfad')
    g.line((57,37,57,44),'#afbfad')
    g.rectangle((34,35,42,44),'#a4a998')
    g.line((34,36,42,36),'#b93b28',2)
    g.rectangle((22,27,25,48),(31,49,60,165))
    return board


def river():
    board,g=panel(108,59)
    shutter(g,'#493039','#5b4044')
    # Concrete bridge towers and two river currents on the old painted panel.
    g.rectangle((1,1,106,20),'#4a2635')
    g.rectangle((2,2,105,19),'#973939')
    g.line((3,3,104,3),'#de9166')
    for x in (10,24):
        g.rectangle((x,6,x+2,14),'#f7bd85')
    g.line([(5,11),(11,6),(18,10),(25,6),(32,11)],'#ffdd9d')
    g.line((4,12,33,12),'#ffdd9d',2)
    for x in (5,14,23):
        g.line([(x,16),(x+4,15),(x+8,16)],'#aea486')
    letters(g,37,4,'长江',15,'#ffdc99',865,1)
    letters(g,72,7,'商店',11,'#fbd9b2',500,2)
    for i in range(13):
        x=2+i*8
        g.rectangle((x,21,x+7,24),'#7e3d3c' if i%2 else '#c09972')
        g.pieslice((x,21,x+7,27),0,180,'#693035' if i%2 else '#9d795d')
    return board


def barber():
    board,g=panel(108,59)
    glass(g,'#866148','#473744')
    # One mirror, one chair and a frosted panel. Most of the shop is dark.
    for x in (9,32):
        g.rounded_rectangle((x,29,x+15,44),2,'#514347','#755a4e')
        g.line((x+1,30,x+7,30),'#a27958')
        g.rectangle((x+4,40,x+12,47),'#432c33')
        g.line((x+8,47,x+8,51),'#72655f')
    g.rectangle((5,2,102,21),'#192632')
    for y,col in [(2,'#9e453d'),(4,'#ab896e'),(19,'#9d7759'),(21,'#6a3438')]:
        g.line((6,y,101,y),col)
    g.rounded_rectangle((24,0,85,23),6,'#652937','#d39a6f')
    # Hand-lettered square shop type. Broad horizontal bars and narrow returns.
    color='#ffdeab'
    for y in (5,10):
        g.line((32,y,38,y),color,2)
    g.line((35,5,35,17),color,2)
    g.line((32,18,38,16),color,2)
    g.rectangle((40,5,49,12),outline=color,width=1)
    g.line((41,8,49,8),color)
    g.line((44,5,44,18),color,2)
    g.line((39,15,49,15),color)
    g.line((38,18,50,18),color,2)
    g.line([(59,4),(57,8),(74,8)],color,2)
    g.line([(65,3),(63,9),(60,14),(56,18)],color,2)
    g.line([(62,11),(71,11),(69,14),(65,17),(60,19)],color,2)
    g.line([(63,12),(67,16),(74,19)],color,2)
    g.line((69,4,71,5),color,2)
    for x in (16,93):
        g.ellipse((x-4,8,x+4,16),outline='#dba875')
        g.line((x-2,12,x+2,12),'#dba875')
    for y in (31,34,37,40): g.line((81,y,95,y),'#665257')
    for dx in (0,7):
        g.ellipse((60+dx,31,65+dx,36),outline='#b09b85')
    g.line((62,35,72,45),'#ac9985')
    g.line((70,35,59,45),'#ac9985')
    return board


def pole():
    board,g=panel(14,40)
    g.rounded_rectangle((0,1,13,39),5,'#152533')
    g.rounded_rectangle((2,2,11,37),4,'#6f8891')
    for y in range(7,33):
        for x in range(2,12):
            stripe=(y+(x-2)*2//3)%14
            palette=('#ac3a33','#f34d40','#ff8970') if stripe<4 else (
                ('#224b82','#3080b9','#7cd5e2') if 7<=stripe<11 else ('#a89080','#ffddac','#ffffd2'))
            g.point((x,y),palette[2 if x in (5,6) else 0 if x in (2,10,11) else 1])
    for y in (5,33):
        g.rectangle((1,y,12,y+2),'#253541')
        g.line((2,y,9,y),'#bfbb9d')
    return board


def pharmacy():
    board,g=panel(108,59)
    shutter(g,'#243d3f','#2c4946')
    g.rectangle((1,6,105,21),'#163835')
    for y in (6,19): g.line((2,y,104,y),'#3f896e',2)
    for x in (14,87):
        g.line((x,12,x+7,12),'#8aab83')
        g.line((x+4,9,x+4,16),'#8aab83')
    g.rounded_rectangle((35,0,70,25),6,'#1b3a37','#56916e')
    g.line((52,4,52,21),'#45cb84',9)
    g.line((42,12,62,12),'#45cb84',9)
    g.line((52,4,52,21),'#aff7b9',4)
    g.line((43,12,61,12),'#aff7b9',4)
    for x in (13,73):
        g.rectangle((x,30,x+11,46),'#81907d')
        g.line((x+2,33,x+8,33),'#175343',2)
        g.line((x+2,40,x+6,40),'#384745')
        g.line((x+2,42,x+9,42),'#384745')
    return board


def clock_shop():
    board,g=panel(108,59)
    shutter(g,'#2f3440','#3a3d49')
    g.rectangle((2,6,105,20),'#2e2a30')
    for y in (8,11,15,18):
        g.line((6,y,101,y),'#9b6e45')
    g.ellipse((37,0,66,29),'#47373a','#251e29',2)
    g.ellipse((40,3,63,26),'#d4ab6a','#825937',2)
    for x,y in [(51,6),(51,23),(43,14),(60,14)]:
        g.point((x,y),'#593621')
    g.line([(46,9),(51,15),(56,11)],'#382f2e',2)
    return board


def blade():
    board,g=panel(24,24)
    g.rounded_rectangle((0,0,23,23),5,'#0c242f')
    g.rounded_rectangle((2,1,22,21),4,'#0c625e','#67c193')
    letters(g,4,3,'24',13,'#fff4ba',900)
    g.line((5,16,18,16),'#fca557',2)
    g.line((8,19,16,19),'#52cfa7')
    return board
