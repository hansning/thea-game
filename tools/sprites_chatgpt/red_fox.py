#!/usr/bin/env python3
"""Generate the red fox sprite sheet for Thea."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT=Path("assets/sprites/red_fox.png")
PAL={"ink":"#2b1e1a","bark":"#4a3428","cream":"#fbf4e4","sand":"#efe2c4",
     "carrot_dark":"#c25a1f","maple":"#e0683a","pumpkin":"#f09a3e",
     "fur_dark":"#4d4845","lake_dark":"#2f5566"}
def poly(d,p,c): d.polygon(p,fill=PAL[c])
def line(d,p,c,w=1): d.line(p,fill=PAL[c],width=w)
def ell(d,b,c): d.ellipse(b,fill=PAL[c])
def frame(face,pose,phase=0):
    im=Image.new("RGBA",(24,24),(0,0,0,0)); d=ImageDraw.Draw(im)
    # Long, brushy tail with a cream tip; the fox's silhouette stays lean.
    if pose=="rest":
        ell(d,(4,13,17,22),"ink"); ell(d,(5,14,16,21),"maple")
        ell(d,(3,17,9,21),"cream")
        ell(d,(12,8,21,17),"ink"); ell(d,(13,9,20,16),"maple")
        poly(d,[(14,10),(13,5),(16,8),(19,5),(21,10)],"ink")
        if face=="front":
            ell(d,(16,11,17,12),"lake_dark"); ell(d,(19,11,20,12),"lake_dark")
            poly(d,[(17,13),(20,14),(18,15)],"cream")
        else: line(d,[(15,10),(19,11)],"carrot_dark")
        return im
    # Tail is placed behind the body and moves slightly through the stride.
    tail=[(7,15),(4,14),(2,12),(2,10),(4,8)] if phase%2==0 else [(7,15),(4,16),(2,18),(3,20),(6,21)]
    line(d,tail,"ink",4); line(d,tail,"maple",2)
    ell(d,(2,7,6,11),"cream")
    # Slender body, dark legs, and pale underside.
    poly(d,[(6,13),(9,10),(14,10),(18,13),(18,18),(15,20),(8,19),(5,16)],"ink")
    poly(d,[(7,13),(10,11),(14,11),(17,14),(17,18),(15,19),(9,18),(6,16)],"maple")
    poly(d,[(10,15),(15,15),(16,18),(11,18),(8,17)],"cream")
    gait=[((9,17),(8,22)),((12,17),(14,22)),((15,17),(14,22)),((17,16),(18,22))]
    for i,(a,b) in enumerate(gait):
        if pose=="walk" and phase%2: b=(b[0]+(1 if i%2==0 else -1),b[1])
        line(d,[a,b],"ink",3); line(d,[a,b],"fur_dark",1)
    # Narrow head, pointed ears and muzzle.
    if face=="front":
        poly(d,[(13,10),(13,5),(16,8),(18,6),(20,10),(21,13),(19,16),(14,15),(12,12)],"ink")
        poly(d,[(14,10),(14,6),(16,9),(18,7),(20,11),(20,13),(18,15),(14,14),(13,12)],"maple")
        poly(d,[(16,13),(22,14),(18,16),(15,15)],"cream")
        ell(d,(16,10,17,11),"lake_dark"); ell(d,(19,10,20,11),"lake_dark")
        ell(d,(20,14,21,15),"ink")
    else:
        poly(d,[(13,10),(12,5),(16,8),(19,6),(21,10),(21,14),(18,16),(14,15),(12,12)],"ink")
        poly(d,[(14,10),(13,7),(16,9),(19,7),(20,11),(20,14),(18,15),(14,14),(13,12)],"maple")
        line(d,[(15,10),(18,11)],"carrot_dark"); line(d,[(17,13),(20,13)],"carrot_dark")
    return im
def main():
    sheet=Image.new("RGBA",(192,48),(0,0,0,0))
    for r,face in enumerate(("front","back")):
        for c in range(8):
            pose="idle" if c<2 else "walk" if c<6 else "rest"
            sheet.alpha_composite(frame(face,pose,c),(c*24,r*24))
    OUT.parent.mkdir(parents=True,exist_ok=True); sheet.save(OUT)
    print(f"Wrote {OUT} ({sheet.width}x{sheet.height})")
if __name__=="__main__": main()
