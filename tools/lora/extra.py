# Second batch of Gemini scenes -> extra training crops (JPEG, for the Mac via git)
import sys; sys.path.insert(0,'/tmp/lora/scripts')
import numpy as np, os
from PIL import Image
from skimage import color
U='/mnt/user-data/uploads/'; R='/home/user/Thea-game/art_raw/refs/'
def lab(im): return color.rgb2lab(np.asarray(im.convert('RGB'))/255.0)
tg=[lab(Image.open(R+'farmstead_target.png').resize((600,600))), lab(Image.open(R+'town_sheet_1.png').crop((768,0,1536,1024)).resize((400,530)))]
tl=np.concatenate([t.reshape(-1,3) for t in tg]); tm,ts=tl.mean(0),tl.std(0)
def match(im,k):
    if k==0: return im
    L=lab(im); m=L.reshape(-1,3).mean(0); s=L.reshape(-1,3).std(0)
    return Image.fromarray((np.clip(color.lab2rgb(L*(1-k)+((L-m)/s*ts+tm)*k),0,1)*255).astype('uint8'))
P={'A':(600,0,1624,1024),'B':(0,280,1024,1304),'C':(1024,380,2048,1404),'D':(0,1024,1024,2048),'E':(1024,820,2048,1844)}
W,S,AU='097eb25d-image.jpg','74462fc9-image.jpg','f7acc302-image.jpg'
season={W:(0,'winter, snow-covered, frozen pond edges'),S:(0.3,'summer, green'),AU:(0,'autumn, red orange and yellow leaves')}
ow=[('farm',(120,820,900,1600),'isometric farm with greenhouse, farmhouse, chicken coop, garden plots, well, small pond, creek with wooden footbridges'),
    ('village',(1020,880,1800,1660),'isometric village, wooden and stone houses, town hall with cupola, square with fountain, lamp posts'),
    ('falls',(240,130,880,770),'isometric woods, waterfall over grey limestone ledges, stone steps, creek, red fox, log'),
    ('harbour',(1280,1180,1900,1800),'isometric lake harbour, wooden docks, rowboats, sailboat, shops, cattails')]
crops=[]
for f,(k,sw) in season.items():
    tag={W:'winter',S:'summer',AU:'autumn'}[f]
    for n,b,cap in ow: crops.append((f'm_{n}_{tag}',f,b,k,f'{cap}, {sw}'))
crops+= [('m_meadow_a','b12d0351-image.jpg',P['A'],0.3,'isometric meadow, rolling hills, rail fence, shrubs, wildflowers, dirt path'),
 ('m_meadow_c','b12d0351-image.jpg',P['C'],0.3,'isometric meadow, wooden water trough, log, wildflowers, girl with black hair in a white apron, dirt paths'),
 ('m_meadow_d','b12d0351-image.jpg',P['D'],0.3,'isometric meadow, black-eyed susans, cornflowers, rocks, rail fence, dirt path'),
 ('m_flowers_a','bed5852a-image.jpg',P['A'],0.3,'isometric flower farm, thatched flower stand with pots and baskets, sunflowers, delphiniums, flower beds, irrigation ditch'),
 ('m_flowers_b','bed5852a-image.jpg',P['B'],0.3,'isometric flower farm, lavender, delphiniums, crates, compost heap with pitchfork and spade, rail fence'),
 ('m_flowers_c','bed5852a-image.jpg',P['C'],0.3,'isometric flower farm, zinnias, daisies, wheelbarrow of flowers, log, girl with black hair'),
 ('m_flowers_d','bed5852a-image.jpg',P['D'],0.3,'isometric flower farm, sunflowers on a trellis, zinnias, wooden sign, rail fence, wildflowers'),
 ('m_house_rooms','47ff254f-image.jpg',(500,380,1580,1460),0.3,'isometric cutaway of a farmhouse upstairs, bed with patchwork quilt, dresser, clawfoot bathtub, stair railing, braided rug, girl with black hair in a white apron'),
 ('m_yard_summer','47ff254f-image.jpg',P['D'],0.3,'isometric farmyard, hoop greenhouse, open woodshed, wash tub, raised beds with seedlings, corn behind a fence, summer'),
 ('m_yard_autumn','a6d97cd5-image.jpg',P['D'],0,'isometric farmyard, hoop greenhouse, open woodshed, wash tub, raised bed with carrots, corn, fallen leaves, autumn'),
 ('m_yard_autumn_e','a6d97cd5-image.jpg',P['E'],0,'isometric farmyard, porch steps, crates of apples, barrel, cart of squash, raised bed of pumpkins, pine tree, fallen leaves, autumn')]
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for i,f,b,k,cap in crops:
    im=Image.open(U+f).convert('RGB').crop(b).resize((1024,1024),Image.LANCZOS); im=match(im,k)
    im.save(f'{out}/{i}.jpg',quality=94); open(f'{out}/{i}.txt','w').write('thea_wc, '+cap)
hoe=Image.open(U+'124957ec-image.png').convert('RGB')
for i,b,cap in [('m_hoe_raise',(0,0,1440,1440),'raising a hoe overhead'),('m_hoe_strike',(1440,0,2880,1440),'striking the ground with a hoe')]:
    hoe.crop(b).resize((1024,1024),Image.LANCZOS).save(f'{out}/{i}.jpg',quality=94)
    open(f'{out}/{i}.txt','w').write(f'thea_wc, chibi girl with dark brown ponytail, light blue shirt, tan apron, dark trousers, brown boots, {cap}, game character sprite, plain white background')
print(len(crops)+2)
