"""Monta os cenarios em arte/fases a partir dos pacotes CC0 do ansimuz.
Uso: python ferramentas/montar_fases.py PASTA   (ind/a.zip, city/a.zip, city2/a.zip, exp/a.zip)"""
import sys, zipfile, io, random, os
from PIL import Image, ImageDraw
D = sys.argv[1]
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'arte', 'fases')
Z = {k: zipfile.ZipFile(f'{D}/{k}/a.zip') for k in ('ind', 'city', 'city2', 'exp')}

def im(k, fim):
    n = [x for x in Z[k].namelist() if x.endswith(fim) and '__MACOSX' not in x][0]
    return Image.open(io.BytesIO(Z[k].read(n))).convert('RGBA')

def salvar(i, n): i.save(f'{O}/{n}.png')

def lado(*ims):
    o = Image.new('RGBA', (sum(i.width for i in ims), max(i.height for i in ims)))
    x = 0
    for i in ims:
        o.paste(i, (x, o.height - i.height)); x += i.width
    return o

c = im('ind', '_bg.png'); salvar(c.resize((c.width * 2, c.height * 2), 0), 'ind_ceu')
salvar(im('ind', 'far-buildings.png'), 'ind_longe'); salvar(im('ind', '0001_buildings.png'), 'ind_meio'); salvar(im('ind', '_foreground.png'), 'ind_perto')
a, b = im('city', 'skyline-a.png'), im('city', 'skyline-b.png')
salvar(lado(a, b, a, a), 'city_ceu'); salvar(im('city', 'background/buildings-bg.png'), 'city_meio'); salvar(im('city', 'background/near-buildings-bg.png'), 'city_perto')
salvar(im('city2', 'background/back.png'), 'city2_ceu'); salvar(im('city2', 'background/middle.png'), 'city2_meio'); salvar(im('city2', 'background/front.png'), 'city2_perto')
for n in (2, 4, 6): salvar(im('exp', f'explosion-{n}.png'), f'exp{n}')

H = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
R = lambda s: [H(x) for x in s.split()]
# rampas do escuro ao claro: estrutura, destaque, caixote
TEMAS = {
    'posto': (R('14121f 262538 3b3d55 565c78 7d87a3 b9c4d6'), R('5a2d1c a85a24 e2a13a ffe08a'), R('24140f 4a2a1c 77472a a56a3a cf9550 f2cc82')),
    'ind': (R('0a1713 142b24 22463a 356656 56907a 9cd0ad'), R('4a3a14 8c7424 cdb445 fff0a0'), R('1c1a14 3d3a2a 635d40 8c845a b8ae7a e6dfb0')),
    'city': (R('05070f 0a1628 10304a 175878 2c94b0 8ff0f0'), R('4a0c4c 98208a e23cb8 ffa8ec'), R('140a24 2c1650 4a2680 7440b4 a870e0 e4c0ff')),
    'city2': (R('16041c 2a0e38 41205c 5c3c8c 94589c d090d0'), R('0a3440 0c5868 1c8498 60d0d8'), R('102028 0c3c48 105c68 1c8490 48b4b8 a8f0e8')),
}

def blocos(nome, est, dst, cx):
    g = random.Random(nome)
    o = Image.new('RGBA', (64, 96), est[1]); p = o.load(); d = ImageDraw.Draw(o)
    # linhas 0-31: beirada com piso, viga e tubulacao
    if nome == 'city2':
        t = im('city2', 'Environment/tileset.png').crop((48, 30, 112, 62)); o.paste(est[0], (0, 0, 64, 32)); o.paste(t, (0, 0), t)
    else:
        for y in range(32):
            tom = [5, 4, 4, 3, 3, 1][y] if y < 6 else (0 if y in (6, 31) else (4 if y == 24 else 3 if 24 < y < 29 else 1 if y >= 29 else 2))
            for x in range(64): p[x, y] = est[tom]
        for x in range(64):
            if x % 16 == 0:
                for y in range(1, 6): p[x, y] = est[1]
            if 2 <= x % 16 <= 13 and x % 2 == 0: p[x, 3] = est[2]
        for k in range(4):
            x = k * 16
            if nome == 'posto':
                for y in range(8, 13):
                    for i in range(16): p[x + i, y] = dst[2] if (i + y) // 4 % 2 == 0 else est[0]
                d.rectangle((x + 2, 15, x + 13, 22), fill=est[1], outline=est[0]); d.line((x + 3, 22, x + 13, 22), fill=est[4])
            elif nome == 'ind':
                d.line((x, 23, x + 8, 8), fill=est[4], width=2); d.line((x + 8, 8, x + 15, 23), fill=est[3], width=2)
                d.rectangle((x + 6, 7, x + 10, 11), fill=est[3]); p[x + 8, 9] = est[5]
            else:
                d.rectangle((x + 1, 9, x + 14, 21), fill=est[1], outline=est[0]); d.line((x + 1, 9, x + 14, 9), fill=est[4])
                for j in range(3): d.line((x + 4, 12 + j * 3, x + 11, 12 + j * 3), fill=dst[2] if k % 2 else est[3])
            for r in (2, 13): p[x + r, 26] = est[5]; p[x + r, 27] = est[1]
    # 32-63: miolo, placas de dois tamanhos com sujeira
    d.rectangle((0, 32, 63, 63), fill=est[1])
    for (x, y, w, h) in ((0, 32, 32, 16), (32, 32, 16, 16), (48, 32, 16, 16), (0, 48, 16, 16), (16, 48, 32, 16), (48, 48, 16, 16)):
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=est[1], outline=est[0])
        d.line((x + 1, y + 1, x + w - 2, y + 1), fill=est[2]); d.line((x + 1, y + 1, x + 1, y + h - 2), fill=est[2])
        for q in ((x + 3, y + 3), (x + w - 4, y + 3), (x + 3, y + h - 4), (x + w - 4, y + h - 4)): p[q] = est[3]
        if w == 32: d.rectangle((x + 8, y + 6, x + 23, y + 9), fill=est[0]); d.line((x + 8, y + 10, x + 23, y + 10), fill=est[2])
        for _ in range(w // 3): p[x + g.randint(2, w - 3), y + g.randint(3, h - 3)] = est[0]
    # 64-95: conteiner 32x32 inteiro e rachado
    for k in range(2):
        x0 = k * 32
        for y in range(32):
            for x in range(32):
                if min(x, y) == 0 or max(x, y) == 31: c = cx[0]
                elif y < 3: c = cx[5 if y == 1 else 4]
                elif x < 3: c = cx[4 if x == 1 else 3]
                elif y > 28 or x > 28: c = cx[1 if max(x, y) == 30 else 2]
                else: c = cx[[3, 4, 3, 2, 1, 2][(x - 4) % 6]]
                p[x0 + x, 64 + y] = c
        d.rectangle((x0 + 7, 75, x0 + 24, 84), fill=cx[1], outline=cx[0])
        for y in range(77, 83):
            for x in range(9, 23): p[x0 + x, y] = dst[2 if y > 77 else 3] if (x + y) // 3 % 2 == 0 else cx[0]
        for q in ((5, 5), (26, 5), (5, 26), (26, 26)): p[x0 + q[0], 64 + q[1]] = cx[5]; p[x0 + q[0], 65 + q[1]] = cx[0]
    for ini in ((40, 66), (58, 70), (47, 94)):
        x, y = ini
        for _ in range(20):
            x = min(61, max(34, x + g.randint(-1, 2 if ini[0] < 50 else 1) - (ini[0] > 50))); y = min(93, max(66, y + (1 if ini[1] < 80 else -1)))
            p[x, y] = cx[0]; p[x + 1, y] = cx[0]
            if g.random() < .35: p[x - 1, y] = cx[5]
    d.polygon([(46, 78), (52, 74), (56, 80), (53, 87), (47, 85)], fill=cx[0]); p[51, 80] = dst[3]; p[50, 82] = dst[2]
    salvar(o, 'blocos_' + nome)

for n, (e, s, c) in TEMAS.items(): blocos(n, e, s, c)
open(f'{O}/CREDITOS.txt', 'w', encoding='utf8').write('Cenarios (ind_*, city_*, city2_*), explosoes (exp*) e as beiradas de blocos_city2:\nLuis Zuno (@ansimuz), ansimuz.com. CC0 / uso livre.\n'
    'https://opengameart.org/content/industrial-parallax-background\nhttps://opengameart.org/content/warped-city\nhttps://opengameart.org/content/warped-city-2\nhttps://opengameart.org/content/animated-explosions\n')
