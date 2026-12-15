# Build the Thea style LoRA training set: crop HUD-free squares, nudge colours toward the target, write captions.
import numpy as np, json, os, sys
from PIL import Image
from skimage import color
U='/mnt/user-data/uploads/'; R='/home/user/Thea-game/art_raw/refs/'
G={0:'1f55450f-Gemini_Generated_Image_fa375dfb.jpeg',1:'3438fb47-Gemini_Generated_Image_b5ce05a6.jpeg',2:'3de92716-Gemini_Generated_Image_f7f34dae.jpeg',3:'45c539f2-Gemini_Generated_Image_17725b71.jpeg',4:'6a011b2f-Gemini_Generated_Image_97b8bcd9.jpeg',5:'862874c4-Gemini_Generated_Image_04d6e332.jpeg',6:'8bf41164-Gemini_Generated_Image_3aa2c17c.jpeg',7:'8eeb321c-Gemini_Generated_Image_1cc49dff.jpeg',8:'90c71625-Gemini_Generated_Image_c2a1cfd1.jpeg',9:'e0095cf7-Gemini_Generated_Image_914a383a.jpeg',10:'e429a951-Gemini_Generated_Image_b6e743a8.jpeg',11:'f4aa8f5d-Gemini_Generated_Image_da80557c.jpeg',12:'ffd9fbab-Gemini_Generated_Image_72e20949.jpeg'}
# HUD-free 1024 squares in the 2048 Gemini frames
P={'A':(600,0),'B':(0,280),'C':(1024,380),'D':(0,1024),'E':(1024,820),'F':(512,512)}
crops=json.load(open(sys.argv[1]))
out=sys.argv[2]; os.makedirs(out,exist_ok=True)
# target colour stats: the ChatGPT farmstead + town scenes (closest to Hans's goal)
def lab(im): return color.rgb2lab(np.asarray(im.convert('RGB'))/255.0)
tg=[lab(Image.open(R+'farmstead_target.png').resize((600,600))), lab(Image.open(R+'town_sheet_1.png').crop((768,0,1536,1024)).resize((400,530)))]
tl=np.concatenate([t.reshape(-1,3) for t in tg]); tm,ts=tl.mean(0),tl.std(0)
def match(im,k):  # move colour mean/spread part way (k) toward the target
    L=lab(im); m=L.reshape(-1,3).mean(0); s=L.reshape(-1,3).std(0)
    M=(L-m)/s*ts+tm; L2=L*(1-k)+M*k
    return Image.fromarray((np.clip(color.lab2rgb(L2),0,1)*255).astype('uint8'))
for c in crops:
    if c['src'].startswith('g'):
        im=Image.open(U+G[int(c['src'][1:])]).convert('RGB'); 
        if 'box' in c: im=im.crop(tuple(c['box'])).resize((1024,1024),Image.LANCZOS)
        else: x,y=P[c['pos']]; im=im.crop((x,y,x+1024,y+1024))
        im=im; im=match(im,0.6)
    else:
        im=Image.open(c['src']).convert('RGB').crop(tuple(c['box']))
        if 'size' in c: im=im.resize(tuple(c['size']),Image.LANCZOS)
    im.save(f"{out}/{c['id']}.png"); open(f"{out}/{c['id']}.txt",'w').write('thea_wc, '+c['cap'])
print(len(crops),'images')
