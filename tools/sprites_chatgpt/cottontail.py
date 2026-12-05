#!/usr/bin/env python3
"""Generate the eastern cottontail sprite sheet for Thea."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT=Path("assets/sprites/cottontail.png")
PAL={"ink":"#2b1e1a","bark":"#4a3428","cream":"#fbf4e4","sand":"#efe2c4",
     "soil":"#7d5535","soil_light":"#9c7048","fur":"#8a8580","fur_dark":"#4d4845",
     "limestone":"#b8ab98","lake_dark":"#2f5566"}
W=H=24
def poly(d,p,c): d.polygon(p,fill=PAL[c])
def line(d,p,c,w=1): d.line(p,fill=PAL[c],width=w)
def ell(d,b,c): d.ellipse(b,fill=PAL[c])
def frame(facing,pose,phase=0):
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    # Cottontail's compact haunches and white tail sit behind its shoulders.
    if pose=="rest":
        ell(d,(5,12,18,22),"ink"); ell(d,(6,13,17,21),"soil_light")
        ell(d,(4,16,9,21),"cream")
        ell(d,(12,8,21,17),"ink"); ell(d,(13,9,20,16),"soil_light")
        poly(d,[(14,10),(13,2),(16,7),(18,8),(19,2),(21,10)],"ink")
        poly(d,[(15,8),(14,4),(16,8)],"sand"); poly(d,[(19,8),(20,5),(20,9)],"sand")
        if facing=="front":
            ell(d,(16,11,17,12),"lake_dark"); ell(d,(19,11,20,12),"lake_dark")
            ell(d,(18,14,19,15),"cream")
        else:
            line(d,[(15,10),(18,11)],"soil")
        return im
    # Tail, torso and legs. Four-frame gait changes the feet, not the ground anchor.
    ell(d,(4,14,9,20),"ink"); ell(d,(5,15,8,19),"cream")
    poly(d,[(7,13),(9,10),(14,10),(18,13),(18,18),(15,21),(8,20),(6,17)],"ink")
    poly(d,[(8,13),(10,11),(14,11),(17,14),(17,18),(15,20),(9,19),(7,17)],"soil_light")
    poly(d,[(9,12),(12,11),(15,13),(14,16),(10,16)],"limestone")
    if pose=="walk":
        legs=[[(9,17),(8,21),(10,22)],[(12,17),(14,20),(13,22)],
              [(9,17),(11,20),(10,22)],[(15,17),(14,20),(16,22)]]
        for i,p in enumerate(legs):
            q=p if phase%2==0 else [(x+(1 if i%2==0 else -1),y) for x,y in p]
            line(d,q,"ink",3); line(d,q,"soil_light",1)
    else:
        line(d,[(9,17),(9,21)],"ink",3); line(d,[(9,18),(9,21)],"soil_light",1)
        line(d,[(15,17),(16,21)],"ink",3); line(d,[(15,18),(16,21)],"soil_light",1)
    # Long ears are the defining silhouette.
    if facing=="front":
        poly(d,[(13,10),(12,1),(15,5),(16,10)],"ink")
        poly(d,[(17,10),(19,1),(21,5),(20,11)],"ink")
        line(d,[(14,8),(14,3)],"sand"); line(d,[(19,9),(20,4)],"sand")
        ell(d,(12,8,21,16),"ink"); ell(d,(13,9,20,15),"soil_light")
        ell(d,(15,11,16,12),"lake_dark"); ell(d,(18,11,19,12),"lake_dark")
        ell(d,(17,13,18,14),"cream")
    else:
        poly(d,[(13,10),(11,1),(15,5),(16,11)],"ink")
        poly(d,[(17,10),(20,1),(21,6),(20,12)],"ink")
        line(d,[(14,8),(13,4)],"sand"); line(d,[(19,9),(20,5)],"sand")
        ell(d,(12,8,21,16),"ink"); ell(d,(13,9,20,15),"soil_light")
        line(d,[(15,10),(18,11)],"soil"); line(d,[(16,13),(19,13)],"soil")
    return im
def main():
    sheet=Image.new("RGBA",(192,48),(0,0,0,0))
    for r,face in enumerate(("front","back")):
        for c in range(8):
            pose="idle" if c<2 else "walk" if c<6 else "rest"
            im=frame(face,pose,c)
            sheet.alpha_composite(im,(c*24,r*24))
    OUT.parent.mkdir(parents=True,exist_ok=True); sheet.save(OUT)
    print(f"Wrote {OUT} ({sheet.width}x{sheet.height})")
if __name__=="__main__": main()
