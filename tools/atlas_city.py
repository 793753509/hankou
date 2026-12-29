"""Compose a single depth-sorted miniature at the same projected coordinates
as the live scene. All sprites are transparent and graded once, city-wide.
"""
from PIL import Image
from fleet import out

def composite(sheet,pt,scene,addresses,sites,trees,keys):
    stack=[]
    def place(key,x,y,depth,offset=None):
        stack.append((depth,key,x,y,offset or scene['offsets'][key]))
    doors=Image.open(out/'doors.png').convert('RGBA')
    w,h=scene['door_atlas']['cell']
    u,v=scene['door_atlas']['pivot']
    textures={}
    def half(img):
        return img.resize((img.width//2,img.height//2),Image.Resampling.LANCZOS)
    for i,a in enumerate(scene['addresses']):
        x,y,b,d=a['rect']
        depth=x+y+(b+d)/2
        place('ext_'+a['id'] if i else 'house',x,y,depth)
        name='door'+str(i)
        textures[name]=half(doors.crop((0,2*i*h,w,(2*i+1)*h)))
        place(name,*a['doors'][0],depth+.01,(-u,-v))
    for i,(floor,kind,x,y,b,d) in enumerate(scene['objects']):
        if floor==0 and kind not in ('car','bike'):
            place('p'+str(i),x,y,x+y+(b+d)*.5)
    for key,x,y,b,d in scene['street']:
        if key not in ('p8','p10','p14','p19'):
            place(key,x,y,x+y+(b+d)*.5)
    for i,item in enumerate(addresses):
        x,y=item['center']
        place('block%03d'%i,x,y,x+y,item['ext'][:2])
    for a,b,k in trees:place(keys[k],a,b,a+b+.42)
    for a,b,key,*_ in sites:place(key,a,b,a+b)
    for _,k,x,y,(dx,dy) in sorted(stack,key=lambda t:t[0]):
        if k not in textures:
            textures[k]=half(Image.open(out/(k+'.png')).convert('RGBA'))
        u,v=pt(x,y)
        sheet.paste(textures[k],(u+dx//2,v+dy//2),textures[k])
