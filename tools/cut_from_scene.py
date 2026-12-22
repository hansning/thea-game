#!/usr/bin/env python3
"""Cut Thea and the red fox out of Hans's Gemini scene pictures (2026-12-21).

Use: python cut_from_scene.py <thea-lora folder> <output folder>
Each entry gives the picture, a box around one figure (x, y, x, y as parts of a
1500 pixel wide copy) and saves it with a clear background. Needs Python 3, Pillow,
numpy and OpenCV (cv2). tools/pack_gemini_heroes.py then makes the game sheets.
"""
import glob
import os
import sys

import cv2
import numpy as np
from PIL import Image

T, F, S = "72e20949", "37c99abc", "5f03f8ce"
PIECES = {
    # Thea, facing front (toward us) and back
    "thea_stand_front": (S, (700, 640, 815, 865)),
    "thea_walk_front_a": (T, (238, 450, 325, 622)),
    "thea_walk_front_b": (T, (300, 1000, 388, 1176)),
    "thea_run_front_a": (T, (560, 700, 674, 868)),
    "thea_run_front_b": (T, (195, 800, 300, 976)),
    "thea_run_front_c": (T, (343, 1170, 463, 1355)),
    "thea_stand_back": (T, (996, 420, 1060, 570)),
    "thea_walk_back_a": (T, (838, 485, 926, 642)),
    "thea_walk_back_b": (T, (538, 1060, 648, 1240)),
    "thea_walk_back_c": (T, (826, 728, 924, 900)),
    "thea_run_back_a": (T, (760, 1030, 866, 1196)),
    "thea_run_back_b": (T, (952, 912, 1056, 1077)),
    "thea_kneel_a": (T, (480, 246, 556, 354)),
    "thea_kneel_b": (T, (1158, 708, 1240, 830)),
    # the red fox
    "fox_stand": (F, (1330, 610, 1452, 692)),
    "fox_walk_a": (F, (168, 262, 286, 326)),
    "fox_walk_b": (F, (828, 476, 940, 556)),
    "fox_walk_c": (F, (70, 320, 174, 376)),
    "fox_walk_d": (F, (834, 652, 948, 722)),
    "fox_run_a": (F, (946, 534, 1068, 616)),
    "fox_run_b": (F, (456, 458, 572, 542)),
    "fox_run_c": (F, (474, 164, 580, 228)),
    "fox_sit_a": (F, (300, 390, 382, 472)),
    "fox_sit_b": (F, (276, 692, 362, 774)),
    "fox_curl_a": (F, (394, 644, 478, 698)),
    "fox_curl_b": (F, (1134, 130, 1200, 172)),
    "fox_sniff": (F, (848, 226, 946, 290)),
}

# spots the colours alone get wrong: her sand-coloured apron on sand, a sleeve, flowers by her hair
HERS = {"thea_stand_front": (740, 740, 772, 800), "thea_stand_back": (1041, 484, 1048, 506)}
NOT_HERS = {"thea_walk_front_b": (300, 1030, 318, 1070)}


def cut(image, box, name):
    fox = name.startswith("fox")
    k = image.shape[1] / 1500
    x0, y0, x1, y1 = (int(v * k) for v in box)
    pad = int(12 * k)
    part = image[max(0, y0 - pad):y1 + pad, max(0, x0 - pad):x1 + pad].copy()
    h, w = part.shape[:2]
    hsv = cv2.cvtColor(part, cv2.COLOR_BGR2HSV)
    hue, sat, val = (hsv[..., i].astype(int) for i in range(3))
    if fox:
        seeds = [(hue < 14) & (sat > 135) & (val > 150)]
    else:      # black hair, blue sleeves, dark trousers; the second try adds pale sleeves and skin
        first = (val < 75) | ((hue > 85) & (hue < 125) & (sat > 35))
        second = (val < 75) | ((hue > 62) & (hue < 130) & (sat > 12) & (val < 215))
        second |= (hue > 3) & (hue < 13) & (sat > 50) & (sat < 130) & (val > 195)
        seeds = [first, second]

    def region(area):
        spot = np.zeros((h, w), bool)
        if area:
            ax, ay, bx, by = (int(v * k) for v in area)
            spot[ay - y0 + pad:by - y0 + pad, ax - x0 + pad:bx - x0 + pad] = True
        return spot

    inside = np.zeros((h, w), bool)
    inside[pad:h - pad, pad:w - pad] = True
    hers = region(HERS.get(name))
    not_hers = region(NOT_HERS.get(name)) & (val > 95)
    keep = np.zeros((h, w), np.uint8)
    for seed in seeds:
        mask = np.where(inside, cv2.GC_PR_BGD, cv2.GC_BGD).astype(np.uint8)
        sure = cv2.morphologyEx((seed & inside).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        near = cv2.dilate(sure, np.ones((9, 9), np.uint8), iterations=2) > 0
        mask[near & inside] = cv2.GC_PR_FGD
        mask[(sure > 0) | hers] = cv2.GC_FGD
        mask[not_hers] = cv2.GC_BGD
        cv2.grabCut(part, mask, None, np.zeros((1, 65)), np.zeros((1, 65)), 8, cv2.GC_INIT_WITH_MASK)
        keep |= ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)).astype(np.uint8)
    keep = cv2.morphologyEx(keep, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    if not fox:      # fill pinholes
        for line in cv2.findContours(keep, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)[0]:
            if cv2.contourArea(line) < 60:
                cv2.drawContours(keep, [line], -1, 1, -1)
    n, label, stats, _ = cv2.connectedComponentsWithStats(keep)
    keep = (label == 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA])).astype(np.uint8)
    alpha = cv2.GaussianBlur(keep * 255, (3, 3), 0)
    out = Image.fromarray(np.dstack([part[..., ::-1], alpha]), "RGBA")
    return out.crop(Image.fromarray(keep * 255).getbbox())


def main():
    source, output = sys.argv[1:3]
    os.makedirs(output, exist_ok=True)
    pictures = {}
    for name, (tag, box) in PIECES.items():
        if tag not in pictures:
            pictures[tag] = cv2.imread(glob.glob(os.path.join(source, "*", "*" + tag + ".*"))[0])
        cut(pictures[tag], box, name).save(os.path.join(output, name + ".png"))


if __name__ == "__main__":
    main()
