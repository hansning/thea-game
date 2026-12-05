#!/usr/bin/env python3
"""Generate Thea's domestic farm-animal sprite sheets.

Run from the repository root:
    python3 tools/sprites_chatgpt/farm_animals.py

Writes nine 192x48 RGBA sheets to assets/sprites/. Each sheet has eight
24x24 frames in front/back rows. All colours are named project palette colours.
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUT=Path("assets/sprites")
P={
 "ink":"#2b1e1a","bark":"#4a3428","driftwood":"#7a6152","limestone":"#b8ab98",
 "sand_light":"#efe2c4","cream":"#fbf4e4","soil":"#7d5535","soil_light":"#9c7048",
 "fence_dark":"#6e4a2e","fence":"#a67c52","grass_dark":"#4f7a3a","leaf_dark":"#3e6b34",
 "wheat_dark":"#b8893a","wheat":"#dcb25a","wheat_light":"#f0d58c","carrot_dark":"#c25a1f",
 "carrot":"#e57c2c","pumpkin":"#f09a3e","barn_dark":"#7c2a22","barn_red":"#a8392b",
 "apple":"#cf4a35","maple":"#e0683a","lake_dark":"#2f5566","lake":"#4a7a8c",
 "lake_light":"#7fa9b5","fur_grey":"#8a8580","fur_dark":"#4d4845"
}
# name: body, shade, belly, head, ear style, tail style, animal group
ANIMALS={
 "dog_guardian":("cream","sand_light","sand_light","cream","flop","plume","dog"),
 "dog_herder":("fur_dark","ink","cream","fur_dark","point","brush","dog"),
 "dog_ratter":("wheat","wheat_dark","cream","wheat","fold","stub","dog"),
 "chicken_white":("cream","sand_light","wheat_light","cream","small","fan","chicken"),
 "chicken_brown":("barn_red","barn_dark","cream","maple","small","fan","chicken"),
 "chicken_blue":("fur_grey","fur_dark","cream","fur_grey","tuft","fan","chicken"),
 "duck":("cream","sand_light","wheat_light","cream","flat","paddle","duck"),
 "sheep":("cream","sand_light","cream","fur_dark","small","wool","sheep"),
 "goat":("soil_light","soil","cream","soil_light","horn","short","goat"),
}
def poly(d,pts,c): d.polygon(pts,fill=P[c])
def line(d,pts,c,w=1): d.line(pts,fill=P[c],width=w)
def rect(d,box,c): d.rectangle(box,fill=P[c])
def ell(d,box,c): d.ellipse(box,fill=P[c])

def draw_one(name,face,pose,phase):
 body,shade,belly,head,ears,tail,group=ANIMALS[name]
 im=Image.new("RGBA",(24,24),(0,0,0,0)); d=ImageDraw.Draw(im)
 resting=pose=="rest"
 # Rear appendages first, keeping all silhouettes inside the frame.
 if group=="dog":
  if tail=="plume":
   line(d,[(7,14),(4,12),(3,9),(5,7)],"ink",3); line(d,[(7,14),(4,12),(3,9),(5,7)],body,1)
  elif tail=="brush":
   line(d,[(7,15),(4,13),(3,11),(5,9)],"ink",3); line(d,[(7,15),(4,13),(3,11),(5,9)],shade,1)
  else:
   ell(d,(3,12,7,16),"ink"); ell(d,(4,13,6,15),body)
 elif group=="chicken":
  poly(d,[(7,12),(4,9),(5,14),(8,16)],"ink")
  poly(d,[(7,12),(5,10),(6,14),(8,15)],shade)
 elif group=="duck":
  poly(d,[(7,14),(4,12),(5,17),(8,18)],"ink")
  poly(d,[(7,14),(5,13),(6,16),(8,17)],shade)
 elif group=="sheep":
  # Short woolly tail
  ell(d,(5,14,9,19),"ink"); ell(d,(6,15,8,18),belly)
 elif group=="goat":
  line(d,[(7,14),(4,13),(3,11)],"ink",2); line(d,[(7,14),(4,13),(3,11)],body,1)

 # Body mass and coat details. Resting animals crouch lower without shifting feet.
 if group=="dog":
  if name=="dog_guardian":
   poly(d,[(5,12),(7,9),(14,9),(19,12),(19,18),(16,21),(7,20),(4,17)],"ink")
   poly(d,[(6,12),(8,10),(14,10),(18,13),(18,18),(15,20),(8,19),(5,17)],body)
   poly(d,[(11,14),(16,14),(17,18),(12,19),(8,17)],belly)
  elif name=="dog_herder":
   poly(d,[(6,12),(9,10),(15,11),(18,14),(17,19),(14,20),(7,19),(5,16)],"ink")
   poly(d,[(7,12),(9,11),(14,12),(17,14),(16,18),(14,19),(8,18),(6,16)],body)
   poly(d,[(10,14),(14,14),(16,18),(10,18),(8,16)],belly)
   poly(d,[(8,11),(10,10),(12,12),(10,14)],"cream")
  else:
   poly(d,[(5,14),(8,12),(15,12),(18,15),(17,20),(7,20),(4,17)],"ink")
   poly(d,[(6,14),(9,13),(15,13),(17,16),(16,19),(8,19),(5,17)],body)
   poly(d,[(10,16),(15,16),(15,19),(9,18)],belly)
 elif group in ("chicken","duck"):
  ell(d,(5,11,19,20),"ink"); ell(d,(6,12,18,19),body)
  ell(d,(10,15,17,19),belly)
  if group=="chicken":
   poly(d,[(6,13),(3,10),(5,15),(8,17)],"ink")
   poly(d,[(7,13),(5,11),(6,15),(9,16)],shade)
 elif group=="sheep":
  # One rounded fleece silhouette, with soft overlapping wool scallops.
  ell(d,(4,10,20,21),"ink")
  ell(d,(5,11,19,20),body)
  for x,y,r in ((7,12,3),(12,10,3),(17,13,3),(7,17,3),(13,17,4),(18,17,2)):
   ell(d,(x-r,y-r,x+r,y+r),body)
  ell(d,(8,16,16,20),belly)
  ell(d,(7,12,3,2), "sand_light")
  ell(d,(13,11,3,2), "cream")
 elif group=="goat":
  poly(d,[(5,12),(8,10),(15,11),(19,14),(18,19),(14,20),(7,19),(4,16)],"ink")
  poly(d,[(6,12),(9,11),(15,12),(18,15),(17,18),(14,19),(8,18),(5,16)],body)
  poly(d,[(10,15),(15,15),(16,18),(10,18),(8,17)],belly)

 # Legs: a simple alternating gait; every foot lands on y=22.
 if not resting:
  if group=="dog" and name=="dog_guardian": xs=(8,11,15,18)
  elif group=="dog" and name=="dog_ratter": xs=(8,11,14,17)
  else: xs=(8,11,15,17)
  for i,x in enumerate(xs):
   dx=((1 if i%2==0 else -1) if pose=="walk" and phase%2 else 0)
   ytop=18 if name=="dog_ratter" or group in ("chicken","duck") else 17
   line(d,[(x,ytop),(x+dx,22)],"ink",2)
   line(d,[(x,ytop+1),(x+dx,21)],shade if group in ("dog","chicken","duck","goat") else "fur_dark",1)
  if group in ("chicken","duck"):
   for x in (9,15):
    line(d,[(x,20),(x-1,22)],"ink",1); line(d,[(x-1,22),(x+1,22)],"carrot",1)
 else:
  # Folded forelegs still touch the common baseline.
  line(d,[(11,18),(13,21)],"ink",2); line(d,[(14,18),(16,21)],"ink",2)

 # Head, neck and breed-specific silhouette.
 if group=="dog":
  if name=="dog_guardian":
   # A distinct broad head, hanging ears and short muzzle keep the face readable.
   ell(d,(11,8,15,15),"ink"); ell(d,(19,8,22,15),"ink")
   ell(d,(12,9,14,14),"sand_light"); ell(d,(20,9,21,14),"sand_light")
   poly(d,[(12,11),(14,7),(17,6),(20,9),(21,13),(19,16),(14,15),(12,13)],"ink")
   poly(d,[(13,11),(15,8),(17,7),(20,10),(20,13),(18,15),(14,14),(13,13)],head)
   poly(d,[(16,12),(20,12),(21,14),(19,16),(16,15)],"cream")
  elif name=="dog_herder":
   poly(d,[(13,10),(13,5),(16,8),(18,5),(21,10),(21,14),(18,16),(14,15),(12,12)],"ink")
   poly(d,[(14,10),(14,6),(16,9),(18,6),(20,10),(20,13),(18,15),(14,14),(13,12)],head)
  else:
   # Rounded head, folded ears and a short muzzle: a small terrier, not a fox.
   ell(d,(12,7,21,16),"ink")
   ell(d,(13,8,20,15),head)
   ell(d,(11,9,14,14),shade); ell(d,(19,9,22,14),shade)
   ell(d,(17,12,21,15),"cream")
  if face=="front":
   ell(d,(16,11,17,12),"lake_dark"); ell(d,(19,11,20,12),"lake_dark")
   ell(d,(19,14,20,15),"ink")
   if name=="dog_guardian":
    poly(d,[(15,13),(18,13),(19,15),(16,15)],"cream")
   elif name=="dog_ratter":
    ell(d,(17,13,20,15),"cream")
  else:
   line(d,[(15,10),(18,11)],shade); line(d,[(16,13),(19,13)],shade)
 elif group=="chicken":
  ell(d,(12,7,21,16),"ink"); ell(d,(13,8,20,15),head)
  if name=="chicken_blue":
   poly(d,[(13,10),(11,9),(12,13),(14,13)],"cream")
   poly(d,[(19,10),(22,9),(21,13),(19,13)],"cream")
  if face=="front":
   ell(d,(16,11,17,12),"ink"); ell(d,(19,11,20,12),"ink")
   poly(d,[(17,13),(20,13),(18,15)],"carrot")
  else:
   line(d,[(15,10),(18,11)],shade)
  # Comb and wattles
  if name=="chicken_blue":
   poly(d,[(15,8),(15,5),(17,6),(18,4),(19,8)],"barn_red")
  else:
   ell(d,(15,5,18,9),"barn_red"); ell(d,(17,4,20,8),"apple")
  poly(d,[(18,15),(20,17),(18,17)],"barn_red")
 elif group=="duck":
  ell(d,(12,7,21,16),"ink"); ell(d,(13,8,20,15),head)
  if face=="front":
   ell(d,(16,11,17,12),"ink"); ell(d,(19,11,20,12),"ink")
   poly(d,[(18,13),(22,14),(18,15)],"carrot")
  else:
   poly(d,[(17,12),(22,13),(18,14)],"carrot")
  # Flat crown, unlike the chicken's comb.
  line(d,[(14,8),(18,7)],"sand_light")
 elif group=="sheep":
  # Small dark face, set into the front of the rounded fleece.
  ell(d,(15,10,20,16),"ink"); ell(d,(16,11,19,15),head)
  poly(d,[(15,11),(13,10),(14,14),(16,14)],"ink")
  poly(d,[(19,11),(21,10),(21,14),(19,14)],"ink")
  if face=="front":
   s=0
   ell(d,(17,12,17,12),"cream"); ell(d,(19,12,19,12),"cream")
   ell(d,(17,14,19,15),"ink")
  else: line(d,[(16,12),(19,12)],"fur_grey")
 elif group=="goat":
  poly(d,[(13,10),(14,6),(17,7),(20,10),(20,15),(17,17),(13,15),(12,12)],"ink")
  poly(d,[(14,10),(15,7),(17,8),(19,10),(19,14),(17,16),(14,14),(13,12)],head)
  # Short backward horns and beard distinguish a goat from a sheep.
  line(d,[(14,9),(12,5),(11,4)],"ink",2); line(d,[(19,9),(21,5),(22,4)],"ink",2)
  line(d,[(17,15),(18,18),(19,19)],"ink",2)
  if face=="front":
   ell(d,(16,11,17,12),"cream"); ell(d,(19,11,20,12),"cream")
   ell(d,(18,14,19,15),"ink")
  else: line(d,[(15,11),(19,12)],"soil")

 return im

def main():
 OUT.mkdir(parents=True,exist_ok=True)
 for name in ANIMALS:
  sheet=Image.new("RGBA",(192,48),(0,0,0,0))
  for row,face in enumerate(("front","back")):
   for col in range(8):
    pose="idle" if col<2 else "walk" if col<6 else "rest"
    sheet.alpha_composite(draw_one(name,face,pose,col),(col*24,row*24))
  path=OUT/(name+".png"); sheet.save(path)
  print(f"Wrote {path} ({sheet.width}x{sheet.height})")
if __name__=="__main__": main()
