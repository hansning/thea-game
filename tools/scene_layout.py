# Map points from the 512px target picture to grid tiles around Thea.
W = H = 44
C = (22, 22)          # Thea's tile
TX, TY = 258, 262     # Thea in the picture
K = 0.6             # picture px -> game screen px (the game shows a little less than the picture, so the layout is squeezed to fit)
def tile(x, y):
    gx, gy = (x - TX) * K, (y - TY) * K
    dc = (gx / 16 + gy / 8) / 2
    dr = (gy / 8 - gx / 16) / 2
    return round(C[0] + dc), round(C[1] + dr)
g = [['a'] * W for _ in range(H)]
def put(ch, x, y, only=None):
    c, r = tile(x, y)
    if 1 <= c <= W and 1 <= r <= H:
        if only is None or g[r-1][c-1] in only:
            g[r-1][c-1] = ch
    return (c, r)
def line(ch, pts, step=4, width=0):
    import math
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        n = int(max(abs(x2-x1), abs(y2-y1)) / step) + 1
        for i in range(n + 1):
            x, y = x1 + (x2-x1)*i/n, y1 + (y2-y1)*i/n
            put(ch, x, y)
            for w in range(1, width+1):
                put(ch, x + w*10, y); put(ch, x - w*10, y)
# the creek: from the waterfall top-left, under the bridge, out bottom-right
creek = [(60,120),(95,175),(130,215),(150,245),(150,275),(145,305),(175,345),(225,385),(300,410),(360,428),(420,445),(520,470)]
line('~', creek, width=0)
# paths (light dirt)
line('d', [(190,300),(258,262),(320,215),(395,170),(440,120)], width=0)
line('d', [(258,262),(300,320),(340,370)], width=0)
# bridge over the creek
for x, y in [(130,305),(145,305),(160,305),(120,300),(170,300)]:
    put('=', x, y, only='~')
# rocks along the creek and around the waterfall
for x, y in [(40,140),(70,130),(110,135),(130,150),(150,175),(165,200),(30,175),(175,245),(110,250),(115,330),(200,400),(240,440),(470,410),(330,440),(90,325)]:
    put('e', x, y, only='a')
# trees: M = maple (red/orange in autumn), Y = birch (yellow), P = pine, O = oak
trees = [('M',140,60),('P',225,60),('Y',265,115),('P',405,45),('P',60,215),('Y',35,255),
         ('P',470,170),('M',475,285),('P',265,375),('M',110,445),('Y',190,460),('Y',300,20),
         ('M',20,60),('P',500,60),('Y',440,330),('M',30,380),
         ('P',300,30),('P',345,60),('P',30,120),('P',500,230),('P',340,470),('P',430,470),
         ('M',470,90),('M',10,300),('Y',180,120),('Y',420,130)]
for ch, x, y in trees:
    put(ch, x, y, only='ae')
put('p', 380, 235, only='a')     # the fallen log
for ln in g: print('"' + ''.join(ln) + '",')
# shrubs (data/plants.lua): sumac and dogwood redden in autumn
kinds = ['base.staghorn_sumac', 'base.serviceberry', 'base.red_osier_dogwood', 'base.american_hazelnut']
bushes = [(200,165),(320,185),(330,300),(440,295),(220,320),(85,330),(130,385),(470,370),(25,330),
          (250,180),(300,280),(185,250),(150,210),(400,385),(60,450),(470,455),(355,250),(410,215)]
out = []
for i, (x, y) in enumerate(bushes):
    c, r = tile(x, y)
    if g[r-1][c-1] == 'a':
        out.append('{ "%s", %d, %d }' % (kinds[i % 4], c, r))
print('SHRUBS ' + ', '.join(out))
for name, x, y in [('thea',258,262),('deer',395,165),('rabbit',382,345),('fox',70,385),('log',380,235)]:
    print(name, tile(x, y))
