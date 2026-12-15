# Cut the pieces off a ChatGPT sprite sheet on a plain grey background.
# python3 tools/cut_sheet.py <sheet.png> <name prefix> <right edge of the sheet part, px>
# Writes <prefix>_<n>.png with see-through backgrounds. Needs Pillow, numpy, scipy.
import sys, numpy as np
from PIL import Image
from scipy import ndimage
src, prefix, xmax = sys.argv[1], sys.argv[2], int(sys.argv[3])
im = Image.open(src).convert('RGB'); a = np.asarray(im).astype(int)
a = a[:, :xmax]
# background = grey of the top-left corner area
bg = np.median(a[5:40, 5:40].reshape(-1, 3), axis=0)
diff = np.abs(a - bg).sum(2)
sat = a.max(2) - a.min(2)
mask = (diff > 28) | (sat > 18)
mask = ndimage.binary_opening(mask, iterations=1)
mask = ndimage.binary_closing(mask, iterations=3)
mask = ndimage.binary_fill_holes(mask)
lab, n = ndimage.label(ndimage.binary_dilation(mask, iterations=6))
out = []
for i, sl in enumerate(ndimage.find_objects(lab)):
    h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
    if h * w < 4000: continue
    m = mask[sl] & (lab[sl] == i + 1)
    # soften edge
    alpha = ndimage.gaussian_filter(m.astype(float), 0.8)
    rgba = np.dstack([a[sl].astype(np.uint8), (alpha * 255).astype(np.uint8)])
    out.append((sl[0].start, sl[1].start, Image.fromarray(rgba, 'RGBA')))
out.sort(key=lambda t: (t[0] // 150, t[1]))
for k, (y, x, img) in enumerate(out):
    img.save(f'{prefix}_{k+1}.png'); print(prefix, k+1, x, y, img.size)
