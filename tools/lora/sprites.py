# Run 2 extras: single sprites (animals, birds, trees, buildings) on flat light grey #D0D0D0, captioned from file names.
import numpy as np, os, sys
from PIL import Image
from scipy import ndimage
G='/mnt/project-files/thea/gemini-art/'; H=G+'handoff/'; T='/home/user/Thea-game/art_raw/town_sheets/'
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
GREY=(208,208,208,255)
def poses(path):
    im=Image.open(path).convert('RGBA'); a=np.asarray(im)[:,:,3]>40
    lab,n=ndimage.label(ndimage.binary_dilation(a,iterations=12))
    boxes=[s for s in ndimage.find_objects(lab) if (s[0].stop-s[0].start)*(s[1].stop-s[1].start)>0.01*a.size]
    boxes.sort(key=lambda s:(round(s[0].start/ (a.shape[0]/3)), s[1].start))   # rows, then left to right
    return im,[(s[1].start,s[0].start,s[1].stop,s[0].stop) for s in boxes]
def place(sub,fill):
    c=Image.new('RGBA',(1024,1024),GREY); w,h=sub.size; k=fill*1024/max(w,h); sub=sub.resize((int(w*k),int(h*k)),Image.LANCZOS)
    c.alpha_composite(sub,((1024-sub.width)//2,(1024-sub.height)//2+int(1024*0.03))); return c.convert('RGB')
n=0
def add(path,name,kind,npose=1,fill=0.72,extra=''):
    global n
    im,bx=poses(path)
    for j,b in enumerate(bx[:npose]):
        place(im.crop(b),fill).save(f'{out}/s_{os.path.basename(path).split(".")[0]}_{j}.jpg',quality=94)
        open(f'{out}/s_{os.path.basename(path).split(".")[0]}_{j}.txt','w').write(f'thea_wc, a single {name}, {kind}full body, isolated on a flat light grey background{extra}')
        n+=1
two={'red_fox':'red fox','raccoon':'raccoon','deer':'white-tailed deer','cottontail_front':'eastern cottontail rabbit','barn_cat':'calico barn cat'}
for f,nm in two.items(): add((G if os.path.exists(G+f+'.webp') else H)+f+'.webp',nm,'',2)
one={'beaver':'beaver','black_bear':'black bear','bobcat':'bobcat','chipmunk':'eastern chipmunk','coyote':'coyote','gray_squirrel':'grey squirrel','groundhog':'groundhog','mink':'mink','muskrat':'muskrat','opossum':'opossum','porcupine':'porcupine','river_otter':'river otter','snowshoe_hare':'snowshoe hare','striped_skunk':'striped skunk','star_nosed_mole':'star-nosed mole'}
for f,nm in one.items(): add(G+f+'.webp',nm,'')
hb={'american_crow':'american crow','blue_jay':'blue jay','canada_goose':'canada goose','great_blue_heron':'great blue heron','mallard_duck':'mallard duck','wild_turkey':'wild turkey','northern_cardinal':'northern cardinal','great_horned_owl':'great horned owl','red_tailed_hawk':'red-tailed hawk','black_capped_chickadee':'black-capped chickadee','common_loon':'common loon','american_toad':'american toad','painted_turtle':'painted turtle','sheep':'sheep','cow':'dairy cow','horse':'horse','goat':'goat','pig':'pig','hen':'hen','donkey':'donkey','border_collie':'border collie dog'}
for f,nm in hb.items(): add(H+f+'.webp',nm,'')
trees={'maple_autumn':'sugar maple tree in autumn, red and orange leaves','maple_summer':'sugar maple tree in summer','white_birch':'white birch tree','white_birch_autumn':'white birch tree in autumn, yellow leaves','red_oak':'red oak tree','red_oak_autumn':'red oak tree in autumn','white_cedar':'eastern white cedar tree','orchard_apple':'apple tree with red apples','staghorn_sumac':'staghorn sumac shrub','serviceberry':'serviceberry shrub'}
for f,nm in trees.items(): add(H+f+'.webp',nm,'',1,0.85)
for f in ['s1_2','s1_4','s1_6','s2_2','s2_5','s2_8','s3_2','s3_5']:
    im=Image.open(T+f+'.png').convert('RGBA'); place(im,0.7).save(f'{out}/s_town_{f}.jpg',quality=94)
    open(f'{out}/s_town_{f}.txt','w').write('thea_wc, a single isometric village building, isolated on a flat light grey background'); n+=1
print(n)
