# python3 cityleaf.py ../../tex/cityleaf.png
# tex/cityleaf.png (build 107): what grows in 1923. Four pictures: two sprays of linden leaves (1923's street trees), a
# tuft of mown grass, a spray of box leaves (hedges). Drawn leaf by leaf, each with its midrib, its veins and its own
# green; colour is bled out past the edges so the smaller versions don't go dark round them.
import cairocffi as cairo, numpy as np, math, random, sys, cv2
S = 512; random.seed(23)
def leaf(c, x, y, a, L, W, col, heart=True):
    c.save(); c.translate(x, y); c.rotate(a)
    c.move_to(0, 0)
    if heart:
        c.curve_to(L*.02, -W*.75, L*.45, -W*.72, L, 0); c.curve_to(L*.45, W*.72, L*.02, W*.75, 0, 0)
    else:
        c.curve_to(L*.25, -W*.6, L*.75, -W*.55, L, 0); c.curve_to(L*.75, W*.55, L*.25, W*.6, 0, 0)
    g = cairo.LinearGradient(0, -W*.5, 0, W*.5); k = random.uniform(.86, 1.1)
    g.add_color_stop_rgb(0, *[min(1, v*k*1.12) for v in col]); g.add_color_stop_rgb(.49, *[v*k for v in col]); g.add_color_stop_rgb(.51, *[v*k*.8 for v in col]); g.add_color_stop_rgb(1, *[v*k*.92 for v in col])
    c.set_source(g); c.fill_preserve(); c.set_source_rgba(col[0]*.45, col[1]*.5, col[2]*.4, .55); c.set_line_width(1.1); c.stroke()
    c.set_source_rgba(min(1,col[0]*1.55), min(1,col[1]*1.4), col[2]*1.3, .75); c.set_line_width(1.5); c.move_to(0,0); c.line_to(L*.93,0); c.stroke()
    c.set_line_width(.8)
    for i in range(1, 6):
        t = i/6.5
        for s in (-1, 1): c.move_to(L*t*.85, 0); c.line_to(L*(t*.85+.17), s*W*.42*(1-t*.75)); c.stroke()
    c.restore()
def spray(seed, small=False):
    random.seed(seed); sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(sf); c.set_line_cap(cairo.LINE_CAP_ROUND)
    base = [(.25,.35,.14), (.3,.4,.16), (.2,.3,.12), (.36,.44,.19), (.27,.34,.15)]          # (build 111: greyer greens, leaves half the size and three times as many)
    if small: base = [(.15,.27,.09), (.19,.32,.11), (.12,.22,.08), (.24,.38,.14)]
    tw = []
    for i in range(7 if not small else 11):
        a = -math.pi/2 + (i-(3 if not small else 5))*(.42 if not small else .3) + random.uniform(-.12,.12); L = S*random.uniform(.36,.47)
        tw.append((a, L))
    for a, L in tw:
        c.set_source_rgb(.28,.2,.12); c.set_line_width(3.2); c.move_to(S/2, S*.93); c.curve_to(S/2, S*.75, S/2+math.cos(a)*L*.6, S*.62+math.sin(a)*L*.55, S/2+math.cos(a)*L, S*.58+math.sin(a)*L); c.stroke()
    order = []
    for a, L in tw:
        n = 34 if not small else 26
        for j in range(n):
            t = .12 + .9*j/n
            x = (1-t)**2*S/2 + 2*t*(1-t)*(S/2+math.cos(a)*L*.45) + t*t*(S/2+math.cos(a)*L); y = (1-t)**2*S*.93 + 2*t*(1-t)*(S*.68+math.sin(a)*L*.4) + t*t*(S*.58+math.sin(a)*L)
            o = S*.055*random.random() if not small else 0; b = random.uniform(0, 6.28); order.append((random.random(), x+math.cos(b)*o, y+math.sin(b)*o, a + (1 if j%2 else -1)*random.uniform(.35,1.25)))
    order.sort()
    for q, x, y, a in order:
        l = random.uniform(27, 42) if not small else random.uniform(22, 32); col = random.choice(base); d = .55+.5*q
        leaf(c, x, y, a, l, l*(.8 if not small else .62), [v*d for v in col], not small)
    return sf
def grass():
    random.seed(5); sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(sf)
    B = []
    for i in range(190): B.append((random.random(), random.uniform(.03,.97)*S, random.uniform(.42,.98)*S*(.75+.25*random.random()), random.uniform(-.3,.3)))
    B.sort()
    for q, x, h, l in B:
        w = random.uniform(5, 9); d = .5+.55*q; col = random.choice([(.29,.39,.15),(.34,.43,.18),(.25,.35,.13),(.43,.45,.23)])
        g = cairo.LinearGradient(0, S, 0, S-h); g.add_color_stop_rgb(0, *[v*d*.45 for v in col]); g.add_color_stop_rgb(.6, *[v*d for v in col]); g.add_color_stop_rgb(1, *[min(1,v*d*1.25) for v in col])
        c.move_to(x-w/2, S); c.curve_to(x-w/2+l*h*.2, S-h*.5, x+l*h*.6, S-h*.8, x+l*h, S-h); c.curve_to(x+l*h*.6+w*.5, S-h*.75, x+w/2+l*h*.2, S-h*.5, x+w/2, S); c.set_source(g); c.fill()
    return sf
def arr(sf):
    a = np.frombuffer(bytes(sf.get_data()), np.uint8).reshape(S, S, 4).astype(np.float32)/255; al = a[..., 3:]; rgb = np.where(al > .01, a[..., :3]/np.maximum(al, .01), 0)
    k = (al[..., 0] > .5).astype(np.float32); acc = rgb*k[..., None]; w = k.copy(); out = rgb.copy()
    for r in (3, 9, 27, 81, 243):
        b = cv2.blur(acc, (r*2+1,)*2); bw = cv2.blur(w, (r*2+1,)*2); hole = (w < .5) & (bw > 1e-4); out[hole] = (b/np.maximum(bw[..., None], 1e-5))[hole]; acc[hole] = out[hole]; w[hole] = 1
    return (np.dstack([out, al])*255).clip(0, 255).astype(np.uint8)
A = np.vstack([np.hstack([arr(spray(3)), arr(spray(8))]), np.hstack([arr(grass()), arr(spray(12, True))])])
cv2.imwrite(sys.argv[1], A)
b = np.full_like(A[..., :3], 150); k = A[..., 3:]/255.; cv2.imwrite('/tmp/ab.png', (A[..., :3]*k + b*(1-k)).astype(np.uint8))
