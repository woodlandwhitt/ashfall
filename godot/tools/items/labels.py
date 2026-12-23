# (build 104) the printing on what you pick up: tex/labels.webp (2048 x 2048, 4 x 8 labels of 512 x 256: colour, and in
# the alpha where the paper has torn away) and tex/grunge.webp (512, tiles: R blotches, G scratches, B pits and dirt).
# item_kit.gd's LABELS names the cells in this order. The brands are the valley's own.
# Run from godot/ : python3 tools/items/labels.py FONTDIR   (FONTDIR: fonts/*.woff2 as .ttf)
import sys, math, glob
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter
FD = sys.argv[1] if len(sys.argv) > 1 else '/tmp/fnt'
G = '/usr/share/fonts/truetype/google-fonts/ofl/'
def fpath(n):
    return {'marker': FD + '/permanent-marker.ttf', 'elite': FD + '/special-elite.ttf', 'stencil': FD + '/stardos-stencil.ttf', 'rock': FD + '/rock-salt.ttf',
        'anton': glob.glob(G + 'anton/*.ttf')[0], 'archivo': glob.glob(G + 'archivoblack/*.ttf')[0], 'serif': sorted(glob.glob(G + 'cardo/*Bold*.ttf') or glob.glob(G + 'cardo/*.ttf'))[0],
        'slab': glob.glob(G + 'archivoblack/*.ttf')[0]}[n]
S = 2
W, H = 512 * S, 256 * S
def F(n, z): return ImageFont.truetype(fpath(n), int(z * S))
class L:
    def __init__(s, bg): s.im = Image.new('RGB', (W, H), bg); s.d = ImageDraw.Draw(s.im); s.cut = None
    def t(s, txt, x, y, f, z, c, w=None, sh=None, a='mm', rot=0):
        while w and s.d.textlength(txt, font=F(f, z)) > w * S and z > 6: z -= 1
        if rot:
            q = Image.new('L', (W, H), 0); ImageDraw.Draw(q).text((x * S, y * S), txt, font=F(f, z), fill=255, anchor=a)
            q = q.rotate(rot, center=(x * S, y * S), resample=Image.BICUBIC); s.im.paste(Image.new('RGB', (W, H), c), (0, 0), q); return s
        if sh: s.d.text(((x + z * .045) * S, (y + z * .055) * S), txt, font=F(f, z), fill=sh, anchor=a)
        s.d.text((x * S, y * S), txt, font=F(f, z), fill=c, anchor=a); return s
    def r(s, x0, y0, x1, y1, c, rad=0): s.d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], rad * S, fill=c); return s
    def o(s, x0, y0, x1, y1, c, w=3, rad=0): s.d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], rad * S, outline=c, width=int(w * S)); return s
    def e(s, x, y, r, c, ry=None): ry = ry or r; s.d.ellipse([(x - r) * S, (y - ry) * S, (x + r) * S, (y + ry) * S], fill=c); return s
    def p(s, pts, c): s.d.polygon([(x * S, y * S) for x, y in pts], fill=c); return s
    def rays(s, x, y, n, r, c):
        for k in range(n):
            a = k * math.tau / n; b = a + math.tau / n / 2
            s.p([(x, y), (x + r * math.cos(a), y + r * math.sin(a)), (x + r * math.cos(b), y + r * math.sin(b))], c)
        return s
    def lines(s, x, y, w, n, c, step=7, seed=1):
        g = np.random.default_rng(seed)
        for k in range(n): s.r(x, y + k * step, x + w * g.uniform(.6, 1), y + k * step + 2.2, c)
        return s
    def haz(s, y0, y1, c1, c2):
        s.r(0, y0, 512, y1, c1)
        for k in range(-2, 34): s.p([(k * 18, y1), (k * 18 + 9, y1), (k * 18 + 9 + (y1 - y0), y0), (k * 18 + (y1 - y0), y0)], c2)
        return s
CR = (232, 218, 182); BK = (28, 24, 22); RD = (168, 32, 26); GN = (52, 84, 46); OC = (214, 160, 48); BL = (34, 62, 108)
A = []
def add(l, tear=.5, **k): A.append((l, tear, k))
# 0 mystery meat
l = L(RD); l.rays(256, 118, 22, 420, (184, 44, 34)); l.r(0, 0, 512, 20, CR).r(0, 236, 512, 256, CR); l.e(256, 168, 92, (120, 60, 40), 40).e(256, 162, 80, (176, 92, 62), 31).e(232, 156, 20, (206, 126, 92), 9).e(286, 168, 12, (140, 68, 48), 6)
l.t('CANNED', 256, 42, 'slab', 24, CR).t('MYSTERY MEAT', 256, 84, 'anton', 58, CR, 380, BK).t("DON'T ASK", 60, 128, 'marker', 20, OC, rot=14).t('NET WT 12 OZ', 450, 214, 'elite', 14, CR); l.lines(18, 160, 90, 8, (220, 160, 140)); add(l)
# 1 ortiz stew
l = L(GN).r(0, 0, 512, 34, CR).r(0, 222, 512, 256, CR).e(256, 150, 74, (92, 50, 26), 46).e(256, 146, 66, (146, 84, 40), 38)
for k, c in enumerate([(206, 120, 40), (190, 176, 96), (106, 136, 60), (206, 120, 40), (190, 176, 96), (110, 52, 34)]): l.e(218 + k * 15, 138 + (k * 7) % 18, 8, c)
l.t('ORTIZ', 256, 62, 'serif', 60, CR, 300, BK).t('RANCH STEW · FEEDS TWO · OR ONE, SAD', 256, 239, 'elite', 17, GN, 480).t('FAMILY RECIPE SINCE THE SKY FELL', 256, 17, 'elite', 16, GN, 480).lines(20, 120, 100, 10, (170, 190, 150)); l.lines(400, 120, 90, 10, (170, 190, 150), seed=4); add(l)
# 2 beans
l = L((196, 116, 36)).r(0, 0, 512, 256, (196, 116, 36)).p([(0, 150), (120, 96), (250, 150), (390, 84), (512, 140), (512, 256), (0, 256)], (120, 52, 28)).e(256, 104, 44, (240, 196, 90))
l.t('CAMPFIRE', 256, 48, 'slab', 40, CR, None, BK).t('BEANS', 256, 176, 'anton', 84, CR, 360, BK).t('HEAT IN CAN · EAT IN DARK', 256, 238, 'elite', 16, CR); add(l)
# 3 hunter's stew
l = L((74, 56, 38)).o(12, 12, 500, 244, CR, 4, 8).t("HUNTER'S", 256, 74, 'serif', 56, CR).t('STEW', 256, 140, 'anton', 70, OC, None, BK).t('WHATEVER WAS SLOWEST', 256, 206, 'elite', 20, CR); add(l)
# 4 coffee
l = L((26, 44, 74)).r(0, 60, 512, 200, CR).t('CHICORY', 256, 100, 'anton', 58, (26, 44, 74)).t('COFFEE', 256, 162, 'slab', 48, RD).t('WAKES THE NEARLY DEAD', 256, 228, 'elite', 20, CR).t('· MORNING WATCH ·', 256, 30, 'elite', 22, OC); add(l)
# 5 sun pop
l = L((226, 104, 28)); l.rays(256, 128, 28, 400, (240, 176, 50)); l.e(256, 128, 104, (250, 214, 96)).t('SUN', 256, 92, 'anton', 74, RD, None, CR).t('POP', 256, 168, 'anton', 74, RD, None, CR).t('IT GLOWS!', 96, 48, 'marker', 26, BK, rot=12).t('*NOT LITERALLY', 430, 230, 'elite', 14, BK); add(l, .35)
# 6 k fizz
l = L((70, 36, 110)).e(120, 60, 16, (150, 90, 200)).e(90, 150, 9, (150, 90, 200)).e(400, 190, 22, (150, 90, 200)).e(430, 90, 10, (150, 90, 200)).e(340, 40, 8, (150, 90, 200)).t('KETARAD', 256, 82, 'anton', 58, (96, 230, 190), None, BK).t('FIZZ', 256, 156, 'marker', 74, CR).t('FLOAT RESPONSIBLY', 256, 228, 'elite', 20, CR); add(l, .35)
# 7 sun pop classic
l = L((160, 28, 24)).r(0, 88, 512, 176, CR).t('Sun Pop', 256, 130, 'serif', 78, RD).t('CLASSIC', 256, 210, 'slab', 34, CR).t('BOTTLED AT MERIDIAN', 256, 46, 'elite', 22, CR); add(l, .35)
# 8 purified
l = L((44, 92, 160)).p([(256, 26), (300, 104), (256, 140), (212, 104)], (180, 216, 240)).e(256, 104, 44, (180, 216, 240)).t('PURIFIED', 256, 176, 'anton', 50, CR).t('HAVEN 12 · RECYCLED WITH PRIDE', 256, 224, 'elite', 20, CR, 470); add(l, .4)
# 9 dirty: masking tape
l = L((206, 192, 150)).t('NOT FOR', 256, 84, 'marker', 60, (60, 40, 30), rot=2).t('DRINKING?', 256, 166, 'marker', 66, (60, 40, 30), rot=-2); add(l, .8)
# 10 rotgut
l = L(CR).o(14, 14, 498, 242, BK, 5).o(24, 24, 488, 232, BK, 2).t('X X X', 256, 58, 'anton', 40, RD).t('TIN ROW', 256, 112, 'serif', 46, BK).t('ROTGUT', 256, 172, 'anton', 70, BK).t('ALSO CLEANS ENGINES', 256, 219, 'elite', 17, BK); add(l, .7)
# 11 glowshine
l = L((22, 30, 18)).e(256, 128, 110, (30, 60, 20)).t('GLOW', 256, 92, 'marker', 74, (150, 250, 90)).t('SHINE', 256, 170, 'marker', 66, (150, 250, 90)); add(l, .4)
# 12 prickly
l = L((224, 96, 136)).t('PRICKLY', 256, 92, 'anton', 72, CR, None, BK).t('POP', 256, 172, 'anton', 72, (120, 190, 90), None, BK)
for x in (56, 456): l.e(x, 140, 24, (76, 130, 66), 60).e(x - 26, 120, 10, (76, 130, 66), 26).e(x + 26, 150, 10, (76, 130, 66), 24)
add(l, .4)
# 13 sour
l = L((166, 200, 70)).t('LUCKY', 256, 84, 'slab', 66, GN).t('SOUR', 256, 162, 'anton', 80, GN).t('SEVEN OUT OF TEN SURVIVE THE FACE', 256, 230, 'elite', 17, BK, 480); add(l, .4)
# 14..18 rounds
def rounds(bg, cal, name, n, band, tear=.45):
    l = L(bg).r(0, 34, 512, 60, band).r(0, 206, 512, 222, band).t(cal, 24, 132, 'anton', 98, CR, 250, BK, a='lm').t(name, 492, 96, 'slab', 32, CR, 240, a='rm').t(n + ' CARTRIDGES', 492, 138, 'elite', 22, CR, 230, a='rm').t('KEEP DRY · KEEP COUNT', 492, 172, 'elite', 16, CR, 230, a='rm').t('MERIDIAN ARSENAL', 256, 47, 'elite', 18, bg).t('LOT ' + str(hash(cal) % 1 + len(cal) * 1217), 256, 239, 'elite', 16, CR); add(l, tear)
rounds((74, 86, 48), '9MM', 'PISTOL', '50', OC); rounds((60, 62, 72), '10MM', 'HAVEN SERVICE', '50', (150, 170, 190)); rounds((106, 62, 36), '.44', 'RANGER MAGNUM', '25', CR); rounds((66, 78, 46), '.308', 'RIFLE', '20', RD)
l = L((146, 34, 28)).r(0, 176, 512, 256, OC).t('12 GAUGE', 256, 82, 'anton', 90, CR, None, BK).t('BUCKSHOT', 256, 150, 'slab', 34, CR).t('25 SHELLS · AIM GENERALLY', 256, 216, 'elite', 24, BK, 480); add(l)
# 19 rad flush
l = L((226, 226, 214)).r(0, 0, 512, 62, (226, 120, 36)).t('RAD FLUSH', 256, 32, 'anton', 46, CR).t('500 ML', 90, 100, 'elite', 26, BK).lines(40, 130, 150, 12, (120, 120, 116), 9); l.e(384, 156, 62, (226, 120, 36)).e(384, 156, 14, CR)
for k in range(3):
    a = k * math.tau / 3 - math.pi / 2
    l.p([(384 + 20 * math.cos(a - .5), 156 + 20 * math.sin(a - .5)), (384 + 56 * math.cos(a - .5), 156 + 56 * math.sin(a - .5)), (384 + 56 * math.cos(a + .5), 156 + 56 * math.sin(a + .5)), (384 + 20 * math.cos(a + .5), 156 + 20 * math.sin(a + .5))], CR)
add(l, .15)
# 20 lead tabs, 21 numb
l = L(CR).r(0, 0, 512, 80, (206, 112, 30)).t('LEAD TABS', 256, 42, 'anton', 58, CR).t('TAKE TWO BEFORE THE GLOW', 256, 114, 'elite', 26, BK, 470).lines(60, 146, 390, 10, (130, 120, 100), 10); add(l, .4)
l = L((236, 232, 220)).r(0, 76, 512, 176, BL).t('NUMB', 256, 126, 'anton', 92, CR).t('FOR PAIN OF ALL KINDS', 256, 40, 'elite', 26, BL).lines(60, 196, 390, 5, (130, 130, 130), 10); add(l, .4)
# 22 stim
l = L((236, 230, 214)).r(0, 0, 512, 40, RD).r(0, 216, 512, 256, RD).t('STIM SHOT', 200, 130, 'anton', 74, RD, 330).r(410, 88, 434, 172, RD).r(380, 118, 464, 142, RD).t('FIELD ISSUE · ONE DOSE', 256, 21, 'elite', 20, CR); add(l, .3)
# 23 cell
l = L((44, 48, 54)); l.haz(0, 34, OC, BK); l.haz(222, 256, OC, BK); l.p([(110, 58), (62, 140), (98, 140), (80, 202), (142, 112), (106, 112), (124, 58)], (90, 210, 240)).t('ENERGY', 320, 96, 'anton', 62, (150, 220, 240)).t('CELL', 320, 164, 'anton', 62, (150, 220, 240)); add(l, .25)
# 24 dust pops
l = L((232, 186, 44)); l.rays(256, 170, 20, 420, (240, 206, 90)); l.t('DUST', 256, 60, 'archivo', 72, RD, None, CR).t('POPS', 256, 124, 'archivo', 72, RD, None, CR).e(256, 212, 96, CR, 38).e(256, 208, 84, (170, 110, 50), 28)
for k in range(14): l.e(186 + k * 10.5, 200 + (k * 13) % 17, 8, (206, 150, 70)); 
add(l, .5)
# 25 fuel
l = L((150, 30, 22)).t('FUEL', 256, 104, 'stencil', 108, CR).haz(172, 200, OC, BK).t('NO OPEN FLAME', 256, 226, 'stencil', 30, CR); add(l, .75, stencil=(150, 30, 22))
# 26 haven rations stencil, 27 ammo can stencil
l = L((60, 74, 84)).t('HAVEN 12', 256, 82, 'stencil', 72, CR).t('RATIONS · 9 DAYS', 256, 156, 'stencil', 40, CR).t('PROPERTY OF THE AUTHORITY', 256, 210, 'stencil', 24, CR); add(l, .5, stencil=(60, 74, 84))
l = L((66, 72, 44)).t('500 RDS', 256, 78, 'stencil', 64, OC).t('LINKED · BALL', 256, 140, 'stencil', 40, OC).t('THIS SIDE UP', 256, 196, 'stencil', 34, OC); add(l, .5, stencil=(66, 72, 44))
# 28 dynamite
l = L((206, 60, 44)).r(0, 60, 512, 196, CR).t('DYNAMITE', 256, 112, 'anton', 72, RD).t('IF WET, WALK AWAY SLOWLY', 256, 170, 'elite', 26, BK, 480); add(l, .5)
# 29 circuit board
l = L((24, 74, 44)); g = np.random.default_rng(5)
for k in range(80):
    x, y = g.integers(2, 62) * 8, g.integers(2, 30) * 8; l1, l2 = g.integers(2, 12) * 8, g.integers(-8, 8) * 8
    l.d.line([(x * S, y * S), ((x + l1) * S, y * S), ((x + l1 + abs(l2) * .5) * S, (y + l2) * S)], fill=(70, 138, 76), width=3 * S, joint='curve'); l.e(x, y, 4.5, (196, 160, 80)).e(x, y, 2, (20, 40, 26))
for k in range(20): l.r(20 + k * 24, 236, 34 + k * 24, 256, (206, 170, 80))
l.t('MERIDIAN CORE  REV C', 256, 14, 'elite', 14, CR); add(l, .0)
# 30 holotape, 31 typed paper
l = L((36, 36, 40)).r(40, 40, 472, 150, CR).lines(60, 104, 380, 4, (150, 140, 120), 10).t('PLAY ME', 256, 74, 'marker', 40, BL).r(130, 176, 382, 236, (16, 16, 18)).e(186, 206, 22, (200, 196, 186)).e(326, 206, 22, (200, 196, 186)).e(186, 206, 9, BK).e(326, 206, 9, BK); add(l, .2)
l = L((218, 204, 166)).lines(40, 34, 430, 20, (110, 96, 76), 10, 9).t('9', 470, 240, 'elite', 18, (110, 96, 76)); add(l, .15)
assert len(A) == 32
def noise(w, h, f, seed, oct=5, tile=False):
    g = np.random.default_rng(seed); out = np.zeros((h, w), np.float32); amp = 1.; tot = 0
    for o in range(oct):
        n = max(2, int(f * 2 ** o)); m = max(2, int(n * h / w)); q = g.random((m, n)).astype(np.float32)
        if tile: q = np.pad(q, 2, mode='wrap'); r = cv2.resize(q, None, fx=w / n, fy=h / m, interpolation=cv2.INTER_CUBIC); ox, oy = int(2 * w / n), int(2 * h / m); r = r[oy:oy + h, ox:ox + w]
        else: r = cv2.resize(q, (w, h), interpolation=cv2.INTER_CUBIC)
        out += r * amp; tot += amp; amp *= .55
    out /= tot; return np.clip((out - out.min()) / (out.max() - out.min()), 0, 1)
at = np.zeros((2048, 2048, 4), np.uint8)
for i, (l, tear, k) in enumerate(A):
    c = np.array(l.im.resize((512, 256), Image.LANCZOS)).astype(np.float32) / 255
    n1, n2, n3 = noise(512, 256, 5, i * 7 + 1), noise(512, 256, 22, i * 7 + 2, 4), noise(512, 256, 3, i * 7 + 3, 3)
    # sun-fade, tea stains, creases, rubbed ink
    grey = c.mean(-1, keepdims=True); c = c * .84 + (grey * .5 + np.array([.42, .37, .28])) * .16
    c *= (1 - .32 * np.clip(n3 - .45, 0, 1)[..., None] * np.array([.6, 1, 1.5])); c = c * (.86 + .2 * n2[..., None])
    for q in range(3 if tear > .1 else 0):
        g = np.random.default_rng(i * 31 + q); x = int(g.integers(30, 480)); xs = (x + 14 * np.sin(np.arange(256) / g.uniform(20, 60) + q)).astype(int)
        for y in range(256): c[y, np.clip(xs[y], 0, 510)] = c[y, np.clip(xs[y], 0, 510)] * .5 + .42; c[y, np.clip(xs[y] + 1, 0, 511)] *= .72
    a = np.ones((256, 512), np.float32)
    if 'stencil' in k:
        # paint through a stencil: only the lettering, worn
        d = np.abs(np.array(l.im.resize((512, 256), Image.LANCZOS)).astype(np.float32) - np.array(k['stencil'])).sum(-1); a = np.clip(d / 90, 0, 1) * np.clip((n1 * .5 + n2 * .5 - .30) * 7, 0, 1)
    elif tear > 0:
        yy, xx = np.mgrid[0:256, 0:512]; edge = np.minimum(np.minimum(yy, 255 - yy) / 26., np.minimum(xx, 511 - xx) / 40. + .5)
        a = np.clip((np.clip(edge, 0, 1) * .55 + n1 * .75 + n2 * .16 - .22 - tear * .42) * 14, 0, 1)
        rim = np.clip(1 - np.abs(a - .5) * 2, 0, 1)[..., None]; c = c * (1 - rim * .6) + np.array([.80, .74, .60]) * rim * .6
    y, x = (i // 4) * 256, (i % 4) * 512
    at[y:y + 256, x:x + 512, :3] = np.clip(c * 255, 0, 255); at[y:y + 256, x:x + 512, 3] = np.clip(a * 255, 0, 255)
Image.fromarray(at).save('tex/labels.webp', quality=88, method=4)
N = 512
R = noise(N, N, 4, 90, 6, True); R = np.clip((R - .5) * 1.5 + .5, 0, 1)
sc = np.zeros((N, N), np.float32); g = np.random.default_rng(3)
for k in range(420):
    x, y, an, ln, v = g.uniform(0, N), g.uniform(0, N), g.normal(.5, .7), g.exponential(38) + 6, g.uniform(.25, 1)
    for ox in (-N, 0, N):
        for oy in (-N, 0, N): cv2.line(sc, (int((x + ox) * 16), int((y + oy) * 16)), (int((x + ox + ln * math.cos(an)) * 16), int((y + oy + ln * math.sin(an)) * 16)), float(v), 1, cv2.LINE_AA, 4)
P = noise(N, N, 34, 17, 3, True); P = np.clip((P - .5) * 1.8 + .5, 0, 1)
Image.fromarray((np.stack([R, np.clip(sc, 0, 1), P], -1) * 255).astype(np.uint8)).save('tex/grunge.webp', quality=92, method=4)
