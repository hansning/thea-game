# Farm test scene: map points from ChatGPT's "Watercolor Farmstead" picture
# (art_raw/refs/farmstead_target.png, 1254 px) to grid tiles around Thea.
# Prints the ground rows, the shrubs and the prop tiles for data/places.lua.
import math
W = H = 56
C = (28, 28)              # Thea's tile
TX, TY = 628, 595         # Thea in the picture
K = 0.4                   # picture px -> game screen px (a little closer in than the picture, Hans)
def tile(x, y):
    gx, gy = (x - TX) * K, (y - TY) * K
    dc = (gx / 16 + gy / 8) / 2
    dr = (gy / 8 - gx / 16) / 2
    return round(C[0] + dc), round(C[1] + dr)
g = [['l'] * W for _ in range(H)]
def inside(c, r): return 1 <= c <= W and 1 <= r <= H
def setc(ch, c, r, only=None):
    if inside(c, r) and (only is None or g[r-1][c-1] in only):
        g[r-1][c-1] = ch
def put(ch, x, y, only=None):
    c, r = tile(x, y); setc(ch, c, r, only); return (c, r)
def line(ch, pts, step=6, only=None):
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        n = int(max(abs(x2-x1), abs(y2-y1)) / step) + 1
        for i in range(n + 1):
            put(ch, x1 + (x2-x1)*i/n, y1 + (y2-y1)*i/n, only)
def block(ch, x, y, cols, rows):          # a building's footprint around a picture point
    c, r = tile(x, y)
    for cc in range(c - cols // 2, c - cols // 2 + cols):
        for rr in range(r - rows // 2, r - rows // 2 + rows):
            setc(ch, cc, rr)
def area(ch, corners, only=None):         # fill between picture points (left, top, right, bottom)
    ts = [tile(x, y) for x, y in corners]
    c1, c2 = min(t[0] for t in ts), max(t[0] for t in ts)
    r1, r2 = min(t[1] for t in ts), max(t[1] for t in ts)
    for c in range(c1, c2 + 1):
        for r in range(r1, r2 + 1): setc(ch, c, r, only)
    return c1, c2, r1, r2
def fence(c1, c2, r1, r2, gaps=()):
    for c in range(c1, c2 + 1):
        for r in (r1, r2):
            if (c, r) not in gaps: setc('f', c, r)
    for r in range(r1, r2 + 1):
        for c in (c1, c2):
            if (c, r) not in gaps: setc('f', c, r)
# wild edges: meadow all round the yard
for r in range(1, H + 1):
    for c in range(1, W + 1):
        x0 = abs(c - C[0]) + abs(r - C[1])
        if x0 > 38: setc('a', c, r)
# paths (light dirt), first so everything else sits on top
line('d', [(60, 560), (330, 700), (560, 880), (700, 970)])       # down-right through the yard
line('d', [(250, 930), (628, 720), (1000, 520), (1200, 420)])    # up-right past the coop
line('d', [(640, 490), (628, 595), (628, 720)])                  # house porch to Thea
line('d', [(300, 500), (480, 420), (640, 490)])
# the fenced corn field (left) and the open vegetable rows (middle, right)
c1, c2, r1, r2 = area('v', [(130, 660), (270, 575), (410, 660), (270, 735)])
fence(c1 - 1, c2 + 1, r1 - 1, r2 + 1)
area('v', [(375, 760), (545, 650), (715, 790), (545, 880)])
area('v', [(690, 660), (790, 610), (890, 690), (790, 730)])
# the hen pen and its coop (right)
c1, c2, r1, r2 = area('l', [(800, 515), (1000, 420), (1220, 505), (1010, 610)])
fence(c1, c2, r1, r2, gaps={(c1 + 2, r2)})
block('8', 990, 480, 2, 2)                 # coop
# buildings: farmhouse, greenhouse (long up-right, so long in rows), open shed
block('1', 600, 425, 4, 3)
block('2', 335, 430, 2, 4)
block('3', 470, 525, 2, 2)
# the pond (bottom right) with its little dock
for y in range(890, 1010, 4):
    for x in range(820, 1110, 4):
        if ((x - 965) / 140) ** 2 + ((y - 950) / 60) ** 2 <= 1: put('~', x, y)
put('=', 895, 1000)
# rocks
for x, y in [(150, 380), (480, 310), (820, 260), (820, 905), (950, 760), (420, 1160), (180, 1180), (510, 1000), (1060, 520)]:
    put('e', x, y, only='la')
# trees: M = maple (red), Y = birch (yellow), P = pine, O = oak
trees = [('M', 350, 190), ('M', 1190, 880), ('M', 265, 1090), ('Y', 660, 270), ('Y', 840, 80),
         ('Y', 1140, 1000), ('P', 570, 110), ('P', 110, 390), ('P', 230, 290), ('P', 130, 950),
         ('P', 560, 1050), ('P', 1130, 270), ('P', 740, 340), ('P', 40, 450), ('P', 1210, 560),
         ('O', 120, 300), ('O', 790, 150), ('Y', 60, 600), ('P', 1230, 640), ('O', 1000, 150),
         ('P', 30, 230), ('M', 30, 1000), ('P', 1240, 1150), ('O', 760, 1180)]
for ch, x, y in trees:
    put(ch, x, y, only='la')
for ln in g: print('"' + ''.join(ln) + '",')
kinds = ['base.staghorn_sumac', 'base.serviceberry', 'base.red_osier_dogwood', 'base.american_hazelnut']
bushes = [(240, 510), (880, 210), (1000, 250), (760, 870), (1100, 1080), (340, 960), (700, 1100),
          (1180, 330), (60, 700), (420, 600), (950, 680), (850, 380)]
out = []
for i, (x, y) in enumerate(bushes):
    c, r = tile(x, y)
    if inside(c, r) and g[r-1][c-1] in 'la':
        out.append('{ "%s", %d, %d }' % (kinds[i % 4], c, r))
print('SHRUBS ' + ', '.join(out))
for name, x, y in [('thea', 628, 595), ('well', 430, 860), ('sheep1', 1020, 315), ('sheep2', 1085, 355), ('goat', 1160, 390), ('duck', 1030, 945)]:
    print(name, tile(x, y))
