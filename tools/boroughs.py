"""The old lanes and the waterfront, in the same metre grid as Jianghan Road.

These eight addresses are appended, not inserted: save coordinates, item ids and
door indices in the central district stay fixed. The waterfront runs along x=62.
"""
from architecture import House

REGIONS=[['汉口老城区',-73,-19],['江汉路',-19,31],['江汉关及江滩',31,62]]
PATROLS=[[-32.45,7.7],[-40.25,-9.6],[-26.8,16.8],[45.6,11.33],[48.5,-8.2],[36.1,19.25]]
# Offset on each return wall. Landings at x +/- .84 are checked by tests/city.gd.
WINDOWS={'noodle':2,'rice':4,'garage':5,'market':2,'river':4,'pharmacy':4,'barber':3.8,
         'clock':4.95,'home':3.25,'court':3.8,'grocer':2.36,'school':4,'attic':4.25,
         'customs':5,'ferry':3.4,'fish':4,'wharf':3.9}

SIZES={'pupil':(1.54,1.02),'board':(2.82,.42),'gramophone':(1.04,.63),'games':(1.54,1.29),
       'pantry':(1.76,.74),'tickets':(2.19,.69),'seats':(2.65,.74),'luggage':(1.3,.92),
       'reel':(1.23,1.23),'catch':(1.86,.86),'ice':(1.38,.76),'cargo':(1.83,1.13),
       'gears':(2.16,.9),'stamp':(1.66,.92),'bell':(1.26,1.1),'locker':(1.59,.62)}

# All floor plans keep a walkable route between the public door and service alley.
BLOCK=[
 ('court','同兴里',-44,0,8,7,4,6,House('laundry',(82,56),'cinnabar','grey',28),None,[
  ('里分客厅','mosaic','red',[('books',3.02,.3,'bread'),('stove',.34,2.54,'rice water'),
     ('games',3.42,3.29,'tea'),('radio',6.25,1.38),('sofa',.37,5.35),('plant',6.79,5.79)]),
  ('朝南卧室','boards','ochre',[('wardrobe',3,.25),('bed',5.16,.45),('screen',5.47,2.77),
     ('desk',.37,5.67,'med'),('gramophone',5.81,5.66),('plant',7.1,5.58)])]),
 ('grocer','惠民小卖部',-29,0,7,6,3.46,5.4,House('attic',(84,),'lime','clay',21,True),None,[
  ('烟糖柜','tile','moss',[('fridge',.4,.4,'water tea'),('pantry',2.38,.31,'bread rice'),
     ('case',.41,2.82,'scissors'),('till',4.96,3.78,'med'),('box',.62,4.51)])]),
 ('school','里分小学',-46,-15,10,8,4.26,7.29,House('steel',(88,61),'wine','parapet'),None,[
  ('三年级教室','wood','jade',[('board',3.38,.15),('pupil',1.02,2.83,'water'),('pupil',1.02,4.95),
     ('pupil',4.02,2.83),('pupil',7.09,2.83,'bread'),('pupil',7.09,4.95),('books',.67,6.9)]),
  ('阅览室','boards','red',[('books',3.42,.32),('books',5.15,.32,'med'),('books',6.88,.32),
     ('desk',3.18,3.21),('desk',6.8,3.21),('divider',5.73,2.8),
     ('sofa',3.3,6.22),('map',7.25,6.09,'tea'),('plant',.74,6.84)])]),
 ('attic','南巷公寓',-32,15,9,8,5.03,6.5,House('shutters',(78,57,53),'slate','clay',37,True),None,[
  ('门房','stone','ochre',[('files',3.01,.29),('desk',3.28,3.14,'water'),('sofa',.52,5.5),
     ('tea',.64,4.27,'bread'),('locker',7.3,.65,'bar'),('tubs',6.97,6.1)]),
  ('合租房','tile','mint',[('bunk',3.15,.42),('bunk',6.04,.42),('stove',5.15,3.61,'rice'),
     ('sink',7.11,3.75),('radio',3.07,5.34),('wardrobe',.45,6.97,'scissors'),('screen',5.32,2.47)]),
  ('琴师阁楼','wood','plum',[('piano',3.38,.44),('bed',5.97,.49),('files',.44,1.08),
     ('screen',5.83,3.3),('desk',5.94,6.53,'med'),('gramophone',.59,6.14),
     ('tea',3.18,4.32,'tea'),('sofa',2.79,5.78)])]),
 ('customs','江汉关钟楼',33,-2,10,9,5,7.26,House('customs',(92,58,53,94),'sand','terrace'),None,[
  ('报关大厅','mosaic','ochre',[('files',3,.3),('files',4.26,.3),('stamp',2,3.15,'water'),
     ('stamp',6.22,3.15,'bread'),('seats',.5,6.67),('seats',6.72,6.67),('plant',9.02,.39)]),
  ('航运图室','boards','jade',[('map',3.18,.48),('map',5.15,.48),('books',7.56,.44,'tea'),
     ('desk',3.1,3.65),('files',.62,7.87,'med'),('divider',5.76,3.14),
     ('desk',7.18,3.64),('sofa',6.86,6.76),('plant',3.07,7.48)]),
  ('值班电台','tile','steel',[('radio',3.27,.39),('locker',5.04,.22,'bar'),('desk',7.31,.43),
     ('cot',.66,6.94,'rice'),('screen',.49,6.34),('map',6.84,4.64),('tea',7.13,7.32,'water')]),
  ('钟机房','stone','red',[('gears',3.6,.51),('gears',6.22,.51),('bell',4.38,3.67),
     ('bench',.51,6.65,'wrench'),('tools',6.82,6.64,'med'),('box',8.17,3.16)])]),
 ('ferry','江滩候船室',49,0,9,7,4,6,House('marine',(94,),'lime','grey',25),None,[
  ('候船大厅','tile','jade',[('tickets',1.08,.29,'water'),('map',3.48,.27),
     ('seats',.38,2.63),('seats',.38,4.61,'tea'),('seats',5.58,4.65),('luggage',7.23,.66,'bread med')])]),
 ('fish','江鲜铺',47,-14,8,7,4.31,6.13,House('works',(80,),'soot','grey',22,True),None,[
  ('鱼市档口','stone','mint',[('sink',.44,1.15),('ice',2.16,.3,'rice'),
     ('catch',2.35,2.93),('catch',4.98,2.93,'water'),('tubs',.54,4.47),('till',5.96,5.48,'tea')])]),
 ('wharf','码头货栈',34,16,10,8,5.16,7.32,House('warehouse',(97,58),'wine','grey',35,True),None,[
  ('转运库','concrete','steel',[('cargo',3.43,.45,'rice bread'),('cargo',3.5,2.03),
     ('cargo',.65,5.4),('luggage',2.87,5.61,'scissors'),('reel',7.3,2.85),('reel',7.27,5.12,'bar')]),
  ('货运调度','boards','ochre',[('map',3.03,.57),('files',5.24,.49),('locker',7.6,.39,'water'),
     ('desk',4.22,3.05,'tea'),('radio',7,3.35),('sofa',3.8,6.43),('plant',7.95,6.54)])])
]

# Axis-aligned physical footprints. All overhead features sit on one of these bases.
# Paths at y=10.3 (main street) and y=-3.1 (alley) deliberately stay clear locally.
STREET={
 'p13':[(-48,4),(-48,17),(-39,15),(-42,21),(-25,24),(-21,3),(-22.49,-12),(-31,-12),
        (-44,-6.24),(-29,-7),(31.4,4),(45.5,2),(47.28,14.3),(46,23.8),(56.24,19.75),(51,-15.82)],
 'p8':[(-43.6,11.42),(-29,8.28),(-31,-5.31),(34,11.4),(46.79,-5.66)],
 'p14':[(-46.4,-5.5),(-37.1,19.3),(35.73,-8.4),(49.1,11.2)],
 'p10':[(-44,7.5),(-36.73,-.93),(-23.78,6.58),(33.9,7.62),(50.28,7.6)],
 'p19':[(-31.76,14.17),(-42.4,-16.2),(52.82,-6.69),(34.78,15.2)],
 'p9':[(-45,8.16),(-30.42,6.03),(-32.48,-5.45),(-41.27,13.7),
       (32.2,7.97),(48.18,7.63),(56.6,7.29),(45.48,-5.64),(36.85,15.27)],
 'p11':[(-36.9,7.19),(-21.8,-15),(55.32,7.23),(44.19,23.92),(32,15.96),(55.35,-12.8)],
 'p12':[(-45.76,7.34),(-29.49,6.32),(-32.29,23.24),(46.47,7.54),(44.54,16.43)],
 'p15':[(-25.9,-6.47),(-37.51,12.42),(42.46,12.44),(59,17)],
 'p23':[(-39.95,-5.54),(-42.41,15.75),(-42.48,17.55),(-47.37,23.48),(-25.45,-8.6),
        (33.48,-6.3),(35.86,-6.3),(52.47,16.44),(54.84,16.44),(52.46,20.35),(54.79,20.35)],
}

# Each new street prop gets its own occluding and collision footprint.
SPECIAL={
 'oldpost':(.28,.29,[(-21,7.52),(-46.63,11.76)]),
 'bundpost':(.28,.29,[(31.29,12.64),(47.64,-.81)]),
 'stonegate':(.83,.71,[(-35.22,6.83)]),
 'jamb':(.83,.71,[(-31.2,6.83)]),
 'stalls':(2.79,1.63,[(-26.7,-12.81),(-40.33,18.48)]),
 'flower':(2.62,.82,[(-42.72,14.35),(-41.34,21.98),(-33.25,-14),(31.75,13.99),(48.62,22.1),(54,23.6)]),
 'bollard':(.63,.63,[(60.33,y) for y in (-17,-9,-1,7,15,23)]),
 'lifebelt':(.32,.28,[(61.06,y) for y in (-13,4.2,20)]),
 'buoy':(1.16,1.23,[(49.25,18),(46.66,-16.24)]),
 'postbox':(.66,.64,[(-29.86,5.17),(-32.59,-11.75),(44,6.73)]),
 'lamp':(.37,.4,[(58.92,7.02),(58.92,13.15),(58.92,19.13),(57.33,16.82),(51,20.12),
                 (-47.04,14.31),(-39.69,14.32),(-21.8,-7.38),(-30.42,-14.31)]),
}

def extra_props(things):
    additions=[]
    for key,positions in STREET.items():
        w,h=things[int(key[1:])][-2:]
        additions.extend([key,x,y,w,h] for x,y in positions)
    for key,(w,h,positions) in SPECIAL.items():
        additions.extend([key,x,y,w,h] for x,y in positions)
    return additions

# Append the next two neighbourhoods without interleaving the existing objects.
import quarters
BLOCK.extend(quarters.BLOCK)
WINDOWS.update(quarters.WINDOWS)
SIZES.update(quarters.SIZES)
PATROLS.extend(quarters.PATROLS)
for key, (w,h,places) in quarters.SPECIAL.items():
    if key not in SPECIAL:
        SPECIAL[key]=(w,h,[])
    else:
        assert SPECIAL[key][:2]==(w,h)
    SPECIAL[key][2].extend(places)
for key,places in quarters.STREET.items():
    STREET.setdefault(key,[]).extend(places)
