"""Authoring plan. All entrances, stairs, furniture and loot use street coordinates."""
import architecture as arch
import boroughs
import shopfronts as signs

# Each room has its own floor finish, wall trim, merchandise and sight lines.
# A furniture tuple is (sprite, x, y, optional supply list), in local metres.
SIZES = {
 'sacks':(1.48,1.02),'oil':(1.72,.64),'scale':(1.36,.87),'counter':(1.92,.76),
 'chair':(.88,.86),'mirror':(1.4,.4),'basin':(1.03,.82),'sofa':(2.1,.88),
 'clock':(.8,.62),'case':(1.86,.78),'bench':(2.02,.9),'tools':(1.94,.59),
 'wheels':(1.32,.83),'lift':(2.66,1.25),'desk':(1.58,.88),'files':(1.18,.6),
 'meds':(1.82,.52),'cot':(2.34,1.02),'fridge':(1.28,.76),'till':(1.49,.85),
 'aisle':(2.15,.76),'box':(1.14,.95),'wardrobe':(1.58,.73),'bed':(2.45,1.8),
 'books':(1.62,.61),'plant':(.66,.66),'tea':(1.25,.77),
 'stove':(1.9,.81),'radio':(1.26,.61),'loom':(1.71,.85),'sink':(1.52,.69),
 'bunk':(2.35,1.12),'piano':(1.93,.85),'divider':(.18,2.02),'screen':(2.15,.16),
 'tubs':(1.25,.9),'fabric':(2.12,.71),'map':(1.63,.81),
}

# Identity, address, x/y, width/depth, front door, back door, exterior, fascia, floors.
# Local order of stair runs alternates at the half-turn so a landing is never ambiguous.
BLOCK = [
 ('noodle','热干面馆',0,0,8,6,3,6,arch.NOODLES,None,[
  ('过早堂','tile','jade',[]),('街坊住家','wood','jade',[])]),
 ('rice','汉口粮油',-3,-14,8,7,3.6,6,arch.RICE,signs.grain,[
  ('称米铺','stone','ochre',[('oil',3,.25),('sacks',.58,3,'rice water'),('sacks',.66,4.24),('scale',4.72,3.9,'bread'),('counter',5.34,5.29),('box',6.66,1.7)]),
  ('粮仓','boards','moss',[('sacks',3.66,.38),('sacks',5.34,.38),('sacks',6.1,1.77,'rice rice'),('box',3.24,3.1),('box',4.5,3.1),('desk',.62,5.62,'water'),('plant',7,5.82)]),
  ('掌柜家','wood','ochre',[('stove',.32,.42,'bread'),('sink',2.27,.46),('divider',4.72,.22),('bed',5.14,.39),('screen',5.55,2.74),('tea',3.27,4.13,'tea'),('sofa',3,5.63),('plant',6.8,5.64)])]),
 ('garage','修车铺',9,-12,7,6,3,5.35,arch.REPAIR,signs.garage,[
  ('修理间','concrete','steel',[('tools',.51,.28,'wrench'),('bench',2.46,.3,'water'),('wheels',.53,2.12),('wheels',.6,4.36),('lift',3.7,3.18,'bar'),('box',5.69,1.27)])]),
 ('market','便利店',19,-15,8,7,4.1,5.8,arch.MARKET,signs.market,[
  ('零售区','tile','jade',[('fridge',2.98,.21,'water'),('fridge',6.66,.24,'tea'),('aisle',.54,3,'bread rice'),('aisle',.54,4.62,'water'),('aisle',5.33,3.19,'bread'),('till',5.65,5.36,'med')]),
  ('夜班宿舍','boards','steel',[('bunk',.46,4.99,'tea'),('bunk',5.21,4.98),('wardrobe',5.98,.38),('desk',3.39,.24,'bread'),('chair',3.74,1.29),('radio',.4,2.72),('plant',7.08,2.3)])]),
 ('river','长江商店',17,-1,9,8,4.45,6.55,arch.RIVER,signs.river,[
  ('布匹百货','mosaic','red',[('fabric',3.2,.24),('fabric',.44,3.18,'water'),('case',5.33,3,'scissors'),('till',1.67,5.77),('fabric',5.86,5.77,'tea'),('plant',7.88,1.16),('plant',.5,6.51)]),
  ('裁缝间','wood','red',[('loom',3.37,.31,'scissors'),('loom',6.27,.36),('chair',3.68,1.5),('chair',6.58,1.55),('fabric',4.71,4.22),('screen',6.57,5.89),('wardrobe',6.92,6.8,'water'),('box',.75,6.29)]),
  ('江运商行','boards','jade',[('map',3.17,.23),('desk',3.46,2.28,'tea'),('chair',3.8,1.14),('divider',5.9,.26),('files',7.17,.34),('files',7.18,1.3),('sofa',1.08,5.92),('tea',4,5.12),('plant',8,6.46)]),
  ('阁楼琴房','wood','plum',[('piano',2.87,.35),('chair',3.39,1.47),('books',4.91,.25,'med'),('books',6.61,.25),('divider',6.53,2.17),('sofa',.55,6.41),('tea',3.72,5.02,'tea'),('radio',7.12,6.74),('plant',7.66,3.2)])]),
 ('pharmacy','街角药房',-15,-11,8,7,3.3,5.75,arch.CHEMIST,signs.pharmacy,[
  ('配药处','tile','mint',[('meds',2.91,.19,'med med'),('meds',.41,2.63,'med'),('counter',4.23,3.13,'water'),('fridge',6.42,1.62),('sofa',.44,5.33),('plant',6.94,5.95)]),
  ('诊疗室','stone','mint',[('cot',4.92,.42,'med'),('screen',5.32,1.92),('meds',2.98,.33),('desk',4.12,4.47,'med'),('chair',4.4,5.64),('sink',.34,5.83),('plant',6.79,5.95)]),
  ('值班室','boards','moss',[('sink',.4,.24),('files',2.12,.2),('cot',4.91,4.99,'water'),('divider',4.61,4.59),('wardrobe',.52,5.77),('desk',5.36,1.08,'med'),('chair',5.5,2.32)])]),
 ('barber','老街理发',-12,1,7,6,3.55,5.75,arch.BARBER,signs.barber,[
  ('理发厅','mosaic','plum',[('mirror',.55,.19),('mirror',2.61,.19),('chair',.78,1.51),('chair',2.86,1.51,'scissors'),('basin',5.38,2.22),('sofa',.37,4.4,'tea'),('till',5.09,4.53),('plant',.37,3.25)])]),
 ('clock','钟表行',-14,14,8,7,4,6,arch.CLOCK,signs.clock_shop,[
  ('钟表陈列','wood','ochre',[('clock',2.95,.26),('clock',4,.26),('clock',6.87,1.34),('case',1.03,3.44,'water'),('case',5.01,3.42),('till',.68,5.57,'bar'),('plant',6.86,5.72)]),
  ('修表间','boards','steel',[('bench',3.1,.43,'wrench'),('tools',5.47,.26),('chair',3.68,1.64),('files',.53,5.59),('case',3.86,4.17,'tea'),('clock',6.8,5.71)]),
  ('藏家书房','wood','plum',[('books',.5,.29),('books',2.18,.28),('clock',6.6,.32),('sofa',.66,5.56),('tea',3.15,4.84),('desk',4.32,2.21,'med'),('chair',4.55,1.11),('plant',6.7,5.74)])]),
 ('home','里分民居',1,18,8,6,3.8,5.98,arch.TENEMENT,None,[
  ('堂屋','stone','moss',[('sink',3.41,.22,'water'),('stove',.51,2.58,'rice'),('sofa',.54,4.38),('radio',6.44,1.47),('tea',5.17,3.62),('tubs',6.31,4.73)]),
  ('卧房','boards','red',[('wardrobe',3.02,.29),('bed',5.17,.32),('divider',4.82,.32),('screen',.3,3.54),('desk',1,4.37,'med'),('radio',5.18,4.69),('plant',6.91,4.75)])]),
]
# The police sidearm is kept in a single box upstairs at the noodle shop.
SUPPLIES={'kitchen':'rice water','shelf':'bread','crate':'gun ammo'}
SIZES.update(boroughs.SIZES)
BLOCK.extend(boroughs.BLOCK)

def addresses():
    result=[]
    for id_,name,x,y,w,h,a,b,design,sign,rooms in BLOCK:
        assert len(rooms)==len(design.floors)
        floors=[]
        for z,(title,finish,trim,items) in enumerate(rooms):
            props=[]
            for obj in items:
                key,u,v,*contents=obj
                sw,sh=SIZES[key]
                assert u>0 and v>0 and u+sw<w and v+sh<h,(id_,key)
                props.append([key,x+u,y+v,sw,sh,contents[0].split() if contents else []])
            floors.append(dict(title=title,props=props))
        result.append(dict(id=id_,name=name,rect=[x,y,w,h],window=[x+w,y+boroughs.WINDOWS[id_]],doors=[[x+a,y+h],[x+b,y]],floors=floors))
    return result
