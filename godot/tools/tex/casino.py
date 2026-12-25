#!/usr/bin/env python3
"""Build 111: the Silver Spur's cards, chips, wheel and reels, drawn here (they had been flat shapes put together by the game):
a worn deck with faces of its own (a courier, a grower, an overseer), clay chips, a roulette wheel in walnut and brass, the
slot machines' pictures; and the felt and the wood of the tables.   casino.py OUTDIR  -> casino.webp felt.webp walnut.webp
"""
import cairocffi as C, numpy as np, cv2, math, sys, random
O = sys.argv[1]; S = 2048; CW, CH = 150, 210; sf = C.ImageSurface(C.FORMAT_ARGB32, S, S); c = C.Context(sf); T = 2 * math.pi; R = random.Random(4)
INK, RED, GOLD, CREAM = (.09, .08, .09), (.66, .09, .07), (.79, .57, .2), (.93, .885, .78)
def rr(x, y, w, h, r): c.new_path(); c.arc(x + w - r, y + r, r, -T / 4, 0); c.arc(x + w - r, y + h - r, r, 0, T / 4); c.arc(x + r, y + h - r, r, T / 4, T / 2); c.arc(x + r, y + r, r, T / 2, T * .75); c.close_path()
def suit(x, y, r, s, col):          # spade heart diamond club, as in casino.gd
	c.save(); c.translate(x, y); c.scale(r, r); c.new_path(); c.set_source_rgba(*col)
	if s in (0, 1):
		if s == 0: c.scale(1, -1); c.translate(0, .08)
		c.move_to(0, .98); c.curve_to(-.25, .55, -1.0, .2, -.95, -.38); c.curve_to(-.9, -.95, -.2, -1.0, 0, -.45); c.curve_to(.2, -1.0, .9, -.95, .95, -.38); c.curve_to(1.0, .2, .25, .55, 0, .98); c.fill()
		if s == 0: c.move_to(0, .1); c.curve_to(.05, -.6, .15, -.85, .42, -1.02); c.line_to(-.42, -1.02); c.curve_to(-.15, -.85, -.05, -.6, 0, .1); c.fill()
	elif s == 2: c.move_to(0, -1); c.curve_to(.25, -.55, .45, -.25, .76, 0); c.curve_to(.45, .25, .25, .55, 0, 1); c.curve_to(-.25, .55, -.45, .25, -.76, 0); c.curve_to(-.45, -.25, -.25, -.55, 0, -1); c.fill()
	else:
		for px, py in ((0, -.5), (-.5, .16), (.5, .16)): c.arc(px, py, .45, 0, T); c.fill()
		c.rectangle(-.18, -.3, .36, .6); c.fill(); c.move_to(0, .0); c.curve_to(.06, .55, .15, .8, .42, .98); c.line_to(-.42, .98); c.curve_to(-.15, .8, -.06, .55, 0, .0); c.fill()
	c.restore()
def text(t, x, y, sz, col, face='PlayB', al=1.): c.select_font_face(face); c.set_font_size(sz); e = c.text_extents(t); c.move_to(x - e[2] / 2 - e[0], y); c.set_source_rgba(*col, al); c.show_text(t)
def P(col, *pts, lw=1.6, close=True, stroke=INK):          # a filled shape; 6 numbers are a curve
	c.new_path(); c.move_to(*pts[0])
	for q in pts[1:]: (c.curve_to if len(q) == 6 else c.line_to)(*q)
	if close: c.close_path()
	if col: c.set_source_rgb(*col); c.fill_preserve()
	if stroke: c.set_source_rgb(*stroke); c.set_line_width(lw); c.stroke()
	c.new_path()
def disc(x, y, r, col, lw=1.6, stroke=INK): c.new_path(); c.arc(x, y, r, 0, T); c.set_source_rgb(*col); c.fill_preserve(); c.set_source_rgb(*stroke); c.set_line_width(lw); (c.stroke if lw else c.new_path)()
SKIN = [(.86, .66, .48), (.62, .41, .27), (.9, .73, .57), (.72, .5, .34)]; BLUE = (.13, .22, .36); GRN = (.2, .33, .18)
def figure(rk, s):          # the top half of one, in a box 98 wide and 84 high, standing on its middle line
	A, B = ((BLUE, RED) if s % 2 == 0 else (RED, BLUE)) if s < 2 else ((RED, GRN) if s == 2 else (GRN, GOLD)); sk = SKIN[(s + 'JQK'.index(rk)) % 4]
	P(A, (3, 84), (5, 60), (12, 47, 30, 44, 38, 41), (60, 41), (68, 44, 86, 47, 93, 60), (95, 84))          # shoulders
	for i in range(5): c.new_path(); c.move_to(8 + i * 5, 84); c.line_to(18 + i * 5, 52); c.move_to(90 - i * 5, 84); c.line_to(80 - i * 5, 52); c.set_source_rgba(*GOLD, .75); c.set_line_width(1.1); c.stroke()
	P(B, (36, 84), (41, 44), (57, 44), (62, 84)); P(sk, (43, 36), (43, 47), (49, 53), (55, 47), (55, 36))
	if rk == 'J':          # the courier: goggles pushed up on a wide hat, a scarf, a letter
		P((.23, .14, .08), (35, 24), (34, 40), (40, 45), (58, 45), (64, 40), (63, 24)); P(sk, (38, 20), (38, 32), (39, 40, 45, 43, 49, 44), (53, 43, 59, 40, 60, 32), (60, 20)); P((.45, .3, .16), (20, 22), (30, 17, 35, 17, 37, 17), (38, 4), (44, 1, 54, 1, 60, 4), (61, 17), (64, 17, 70, 17, 78, 22), (62, 27, 36, 27, 20, 22)); P(A, (37, 17), (38, 12), (60, 12), (61, 17), (54, 19, 44, 19, 37, 17))
		for x in (43, 55): disc(x, 12, 4.6, GOLD); disc(x, 12, 2.8, (.55, .75, .78), 1)
		P(B, (36, 43), (42, 48, 56, 48, 62, 43), (64, 51), (56, 56, 42, 56, 34, 51)); P(B, (58, 52), (68, 60), (66, 74), (60, 72), (56, 56)); P(CREAM, (10, 58), (32, 52), (37, 68), (15, 74)); P(None, (10, 58), (25, 64), (32, 52), close=False); disc(25, 64, 2.6, RED, .8)
	elif rk == 'Q':          # the grower: braids, a crown of wheat, a seedling in her hand
		P((.3, .14, .06), (33, 20), (28, 40), (30, 62), (38, 62), (39, 40), (59, 40), (60, 62), (68, 62), (70, 40), (65, 20)); P(sk, (38, 18), (38, 31), (40, 39, 45, 43, 49, 43), (53, 43, 58, 39, 60, 31), (60, 18)); P((.3, .14, .06), (36, 24), (34, 12, 42, 6, 49, 6), (56, 6, 64, 12, 62, 24), (57, 16, 53, 14, 49, 13), (45, 14, 41, 16, 36, 24))
		for i in range(9): a = math.pi * (1.08 + i * .105); x, y = 49 + math.cos(a) * 17, 22 + math.sin(a) * 16; P(GOLD, (x, y), (x + math.cos(a) * 3 - 3, y + math.sin(a) * 6), (x + math.cos(a) * 11, y + math.sin(a) * 11), (x + math.cos(a) * 3 + 3, y + math.sin(a) * 6), lw=1)
		for x in (34, 64):
			for k in range(4): disc(x, 43 + k * 5.4, 3.6, (.36, .18, .08), 1)
		P(sk, (70, 66), (80, 62), (86, 68), (78, 76), (70, 73)); P(None, (78, 66), (78, 52, 77, 50, 78, 44), close=False, stroke=GRN, lw=2.2); P((.3, .5, .2), (78, 50), (86, 48, 90, 42, 90, 38), (82, 38, 78, 43, 78, 50), lw=1); P((.3, .5, .2), (78, 54), (70, 52, 66, 47, 66, 42), (74, 43, 78, 47, 78, 54), lw=1)
	else:          # the overseer: a crown cut from a gear, a beard, a key as long as his arm
		P((.55, .53, .5), (36, 22), (34, 44), (40, 58), (49, 64), (58, 58), (64, 44), (62, 22)); P(sk, (38, 18), (38, 31), (42, 36), (56, 36), (60, 31), (60, 18)); P((.55, .53, .5), (38, 30), (44, 34), (49, 32), (54, 34), (60, 30), (61, 46), (54, 56), (49, 60), (44, 56), (37, 46))
		for i in range(5): c.new_path(); c.move_to(41 + i * 4, 40); c.line_to(44 + i * 2.5, 55); c.set_source_rgba(.3, .28, .27, .8); c.set_line_width(1); c.stroke()
		P(GOLD, (33, 20), (32, 6), (37, 6), (38, 11), (42, 11), (42, 3), (47, 3), (47, 10), (51, 10), (51, 3), (56, 3), (56, 11), (60, 11), (61, 6), (66, 6), (65, 20), (56, 23, 42, 23, 33, 20)); disc(49, 16, 2.6, RED, 1); disc(40, 16, 1.6, BLUE, 1); disc(58, 16, 1.6, BLUE, 1)
		P(GOLD, (14, 84), (14, 42), (19, 42), (19, 84), lw=1.3); disc(16.5, 36, 8.5, GOLD); disc(16.5, 36, 4, CREAM, 1.3); P(GOLD, (19, 66), (28, 66), (28, 70), (24, 70), (24, 74), (28, 74), (28, 79), (19, 79), lw=1.3); P(sk, (10, 58), (23, 56), (24, 64), (11, 66))
	ey = 27 if rk != 'K' else 26
	for x in (44, 54): c.new_path(); c.save(); c.translate(x, ey); c.scale(1, .6); c.arc(0, 0, 3, 0, T); c.restore(); c.set_source_rgb(.97, .95, .9); c.fill(); disc(x + .4, ey, 1.25, INK, 0); P(None, (x - 4, ey - 4), (x, ey - 5.6, x + 1, ey - 5, x + 4, ey - 3.6), close=False, lw=1.5)
	P(None, (49, ey + 1), (47.4, ey + 6.4), (50.4, ey + 6.6), close=False, lw=1.1)
	if rk != 'K': P(RED if rk == 'Q' else (.5, .2, .14), (45.4, 37.4), (47, 36, 48, 36, 49, 36.6), (50, 36, 51, 36, 52.6, 37.4), (51, 39.4, 47, 39.4, 45.4, 37.4), lw=.7)
PIP = {1: [(0, 0)], 2: [(0, -1), (0, 1)], 3: [(0, -1), (0, 0), (0, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)], 5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)], 6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)], 7: [(-1, -1), (1, -1), (0, -.5), (-1, 0), (1, 0), (-1, 1), (1, 1)], 8: [(-1, -1), (1, -1), (0, -.5), (-1, 0), (1, 0), (0, .5), (-1, 1), (1, 1)], 9: [(x, y) for x in (-1, 1) for y in (-1, -.333, .333, 1)] + [(0, 0)], 10: [(x, y) for x in (-1, 1) for y in (-1, -.333, .333, 1)] + [(0, -.667), (0, .667)]}
RK = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K']
for s in range(4):
	for i, rk in enumerate(RK):
		c.save(); c.translate(i * CW, s * CH); rr(3, 3, CW - 6, CH - 6, 11); c.set_source_rgb(*CREAM); c.fill_preserve(); c.set_source_rgb(.55, .5, .4); c.set_line_width(1.6); c.stroke(); col = RED if s in (1, 2) else INK
		for k in (0, 1):
			c.save()
			if k: c.translate(CW, CH); c.rotate(math.pi)
			text(rk, 19, 34, 28 if rk != '10' else 24, col); suit(19, 49, 9.5, s, (*col, 1)); c.restore()
		if rk in 'JQK':
			rr(32, 18, CW - 64, CH - 36, 4); c.set_source_rgb(.95, .9, .76); c.fill()
			for k in (0, 1):
				c.save()
				if k: c.translate(CW, CH); c.rotate(math.pi)
				c.rectangle(32, 18, CW - 64, CH / 2 - 18); c.clip(); c.translate(CW / 2 - 49 * .9, CH / 2 - 84); c.scale(.9, 1.); figure(rk, s); c.restore()
			c.new_path(); c.move_to(32, CH / 2); c.line_to(CW - 32, CH / 2); c.set_source_rgb(*GOLD); c.set_line_width(2.4); c.stroke(); rr(32, 18, CW - 64, CH - 36, 4); c.set_source_rgb(*INK); c.set_line_width(1.5); c.stroke()
			for k in (0, 1):
				c.save()
				if k: c.translate(CW, CH); c.rotate(math.pi)
				suit(43, 31, 8, s, (*col, 1)); c.restore()
		elif rk == 'A':
			suit(CW / 2, CH / 2, 36, s, (*col, 1))
			if s == 0: suit(CW / 2, CH / 2 + 1, 27, s, (*CREAM, 1)); suit(CW / 2, CH / 2 + 1, 24, s, (*INK, 1)); text('SPUR', CW / 2, CH / 2 + 7, 12, GOLD, 'Rye')
		else:
			for x, y in PIP[int(rk)]:
				c.save(); c.translate(CW / 2 + x * 26, CH / 2 + y * 62)
				if y > .01: c.rotate(math.pi)
				suit(0, 0, 13, s, (*col, 1)); c.restore()
		c.restore()
# the back: a spur in a wheel, in red
Y = 4 * CH; c.save(); c.translate(0, Y); rr(3, 3, CW - 6, CH - 6, 11); c.set_source_rgb(*CREAM); c.fill_preserve(); c.set_source_rgb(.55, .5, .4); c.set_line_width(1.6); c.stroke(); rr(12, 12, CW - 24, CH - 24, 6); c.set_source_rgb(.47, .07, .06); c.fill_preserve(); c.save(); c.clip(); c.set_line_width(1.3); c.set_source_rgba(.92, .75, .5, .5)
for i in range(-20, 40): c.move_to(i * 12, 0); c.line_to(i * 12 + CH, CH); c.move_to(i * 12, 0); c.line_to(i * 12 - CH, CH)
c.stroke()
c.restore(); disc(CW / 2, CH / 2, 40, (.47, .07, .06), 2.4, GOLD)
for i in range(8): c.save(); c.translate(CW / 2, CH / 2); c.rotate(i * T / 8); P(GOLD, (-5, -12), (0, -35), (5, -12), lw=.8); c.restore()
disc(CW / 2, CH / 2, 13, GOLD, 1.2); disc(CW / 2, CH / 2, 6, (.47, .07, .06), 1.2); c.restore()
# clay chips
for i, (v, col) in enumerate({5: (.86, .83, .75), 10: (.11, .24, .52), 25: (.09, .36, .17), 50: (.6, .09, .07), 100: (.09, .09, .1), 250: (.83, .6, .15), 500: (.36, .13, .43)}.items()):
	x, y, r = 160 + i * 136 + 64, Y + 70, 60; dk = v in (5, 250); ed = (.62, .1, .08) if v == 5 else ((.2, .1, .05) if v == 250 else (.93, .9, .82)); g = C.RadialGradient(x - 14, y - 16, 5, x, y, r); g.add_color_stop_rgb(0, *[min(1, q * 1.22 + .02) for q in col]); g.add_color_stop_rgb(1, *[q * .8 for q in col]); c.new_path(); c.arc(x, y, r, 0, T); c.set_source(g); c.fill()
	for k in range(8): a = k * T / 8; c.new_path(); c.arc(x, y, r, a - .19, a + .19); c.arc_negative(x, y, r * .8, a + .15, a - .15); c.close_path(); c.set_source_rgb(*ed); c.fill()
	for q, lw, al in ((.985, 2.2, .5), (.79, 1.6, .55), (.6, 1.4, .7)): c.new_path(); c.arc(x, y, r * q, 0, T); c.set_source_rgba(*((0, 0, 0) if q != .6 else ed), al); c.set_line_width(lw); c.stroke()
	for k in range(24): a = k * T / 24; disc(x + math.cos(a) * r * .7, y + math.sin(a) * r * .7, 1.5, ed, 0)
	c.new_path(); c.arc(x, y, r * .57, 0, T); c.set_source_rgba(*(CREAM if not dk else (.98, .95, .86)), .94); c.fill(); text(str(v), x, y + 11, 34 if v < 100 else 27, INK if v not in (50,) else RED)
# the reels' pictures: club, diamond, star, trefoil, bar, seven (casino.gd's 0 to 5)
def shine(x, y, r): g = C.LinearGradient(x, y - r, x, y + r); g.add_color_stop_rgba(0, 1, 1, 1, .5); g.add_color_stop_rgba(.48, 1, 1, 1, .08); g.add_color_stop_rgba(.5, 0, 0, 0, .0); g.add_color_stop_rgba(1, 0, 0, 0, .4); return g
def star(x, y, r, q=.42):
	c.new_path()
	for i in range(10): a = -T / 4 + i * T / 10; k = r if i % 2 == 0 else r * q; c.line_to(x + math.cos(a) * k, y + math.sin(a) * k)
	c.close_path()
for i in range(6):
	x, y, r = 900 + (i % 3) * 230 + 115, 1080 + (i // 3) * 230 + 115, 92; c.push_group()
	if i == 0: suit(x, y, r + 6, 3, (.04, .2, .08, 1)); suit(x, y, r - 4, 3, (.1, .5, .2, 1))
	elif i == 1:
		suit(x, y, r + 6, 2, (.05, .1, .35, 1)); suit(x, y, r - 4, 2, (.2, .42, .9, 1))
		for a, b in (((0, -88), (0, 88)), ((-64, 0), (64, 0)), ((-30, 0), (0, -88)), ((30, 0), (0, -88)), ((-30, 0), (0, 88)), ((30, 0), (0, 88))): c.new_path(); c.move_to(x + a[0], y + a[1]); c.line_to(x + b[0], y + b[1]); c.set_source_rgba(.85, .93, 1, .55); c.set_line_width(2.5); c.stroke()
	elif i == 2:
		star(x, y + 6, r + 10); c.set_source_rgb(.45, .26, .03); c.set_line_width(8); c.set_line_join(C.LINE_JOIN_ROUND); c.stroke_preserve(); c.fill(); star(x, y + 6, r + 2); c.set_source_rgb(.96, .7, .12); c.fill()
		for k in range(5): a = -T / 4 + k * T / 5; b = a + T / 10; c.new_path(); c.move_to(x, y + 6); c.line_to(x + math.cos(a) * (r + 2), y + 6 + math.sin(a) * (r + 2)); c.line_to(x + math.cos(b) * (r + 2) * .42, y + 6 + math.sin(b) * (r + 2) * .42); c.close_path(); c.set_source_rgba(.5, .25, 0, .35); c.fill()
	elif i == 3:
		disc(x, y, r + 2, (.96, .78, .1), 6, (.3, .2, .02))
		for k in range(3): a = -T / 4 + k * T / 3; c.new_path(); c.arc(x, y, r * .86, a - T / 12, a + T / 12); c.arc_negative(x, y, r * .27, a + T / 12, a - T / 12); c.close_path(); c.set_source_rgb(*INK); c.fill()
		disc(x, y, r * .16, INK, 0)
	elif i == 4: rr(x - 108, y - 44, 216, 88, 12); c.set_source_rgb(*INK); c.fill_preserve(); c.set_source_rgb(*GOLD); c.set_line_width(6); c.stroke(); text('BAR', x, y + 26, 76, (.97, .92, .8), 'Rye')
	else:
		c.select_font_face('Rye'); c.set_font_size(230); e = c.text_extents('7'); c.move_to(x - e[2] / 2 - e[0], y - e[3] / 2 - e[1]); c.text_path('7'); c.set_source_rgb(.3, .02, .02); c.set_line_width(14); c.set_line_join(C.LINE_JOIN_ROUND); c.stroke_preserve(); c.set_source_rgb(*GOLD); c.set_line_width(7); c.stroke_preserve(); c.set_source_rgb(.8, .08, .06); c.fill()
	c.pop_group_to_source(); c.paint(); c.push_group(); c.set_operator(C.OPERATOR_OVER); c.pop_group()
	c.save(); c.set_operator(C.OPERATOR_ATOP); c.rectangle(x - 114, y - 114, 228, 228); c.set_source(shine(x, y, r + 8)); c.fill(); c.restore()
# the wheel: walnut and brass
x, y, W = 440, 1080 + 440 + 8, 436; WH = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]; REDS = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}; seg = T / 37
def ring(r0, r1, stops):
	g = C.RadialGradient(x, y, r0, x, y, r1); [g.add_color_stop_rgb(p, *q) for p, q in stops]; c.new_path(); c.arc(x, y, r1, 0, T); c.arc_negative(x, y, r0, 0, -T) if r0 else None; c.set_source(g); c.fill()
ring(0, W, [(0, (.2, .1, .05)), (1, (.2, .1, .05))]); ring(W * .84, W, [(0, (.13, .06, .03)), (.25, (.36, .19, .09)), (.6, (.45, .25, .12)), (.9, (.27, .13, .06)), (1, (.1, .05, .02))])
for i in range(260): a = R.uniform(0, T); q = R.uniform(.86, .985) * W; c.new_path(); c.arc(x, y, q, a, a + R.uniform(.05, .5)); c.set_source_rgba(.08, .03, .01, R.uniform(.05, .28)); c.set_line_width(R.uniform(.6, 2)); c.stroke()
for i in range(8): a = i * T / 8; c.save(); c.translate(x + math.cos(a) * W * .915, y + math.sin(a) * W * .915); c.rotate(a + (T / 4 if i % 2 else 0)); P(GOLD, (-13, 0), (0, -6), (13, 0), (0, 6), lw=1.2, stroke=(.3, .2, .05)); c.restore()
B = [(0, (.4, .27, .08)), (.5, (.95, .8, .45)), (1, (.4, .27, .08))]; ring(W * .825, W * .845, B)
for i, n in enumerate(WH):
	a = -T / 4 + (i - .5) * seg; col = (.05, .4, .19) if n == 0 else ((.62, .08, .06) if n in REDS else (.06, .06, .065)); g = C.RadialGradient(x, y, W * .5, x, y, W * .83); g.add_color_stop_rgb(0, *[q * .45 for q in col]); g.add_color_stop_rgb(.42, *[q * .75 for q in col]); g.add_color_stop_rgb(.45, *[min(1, q * 1.25) for q in col]); g.add_color_stop_rgb(1, *col); c.new_path(); c.arc(x, y, W * .825, a, a + seg); c.arc_negative(x, y, W * .5, a + seg, a); c.close_path(); c.set_source(g); c.fill(); c.new_path(); c.move_to(x + math.cos(a) * W * .5, y + math.sin(a) * W * .5); c.line_to(x + math.cos(a) * W * .825, y + math.sin(a) * W * .825); c.set_source_rgb(.8, .62, .28); c.set_line_width(2.6); c.stroke(); m = a + seg / 2; c.save(); c.translate(x + math.cos(m) * W * .762, y + math.sin(m) * W * .762); c.rotate(m + T / 4); text(str(n), 0, 11, 31, (.97, .94, .86)); c.restore()
ring(W * .635, W * .65, B); ring(W * .485, W * .505, B); ring(0, W * .485, [(0, (.55, .32, .15)), (.6, (.38, .2, .09)), (1, (.17, .08, .035))])
for i in range(200): a = R.uniform(0, T); q = R.uniform(.12, .47) * W; c.new_path(); c.arc(x, y, q, a, a + R.uniform(.05, .7)); c.set_source_rgba(.08, .03, .01, R.uniform(.05, .25)); c.set_line_width(R.uniform(.6, 2)); c.stroke()
for i in range(4): c.save(); c.translate(x, y); c.rotate(i * T / 4); g = C.LinearGradient(0, -11, 0, 11); g.add_color_stop_rgb(0, .5, .34, .1); g.add_color_stop_rgb(.4, 1, .87, .55); g.add_color_stop_rgb(1, .4, .26, .07); c.new_path(); c.move_to(20, -9); c.line_to(W * .37, -5); c.line_to(W * .37, 5); c.line_to(20, 9); c.close_path(); c.set_source(g); c.fill(); g = C.RadialGradient(W * .39 - 5, -6, 1, W * .39, 0, 17); g.add_color_stop_rgb(0, 1, .95, .75); g.add_color_stop_rgb(1, .5, .33, .1); c.new_path(); c.arc(W * .39, 0, 17, 0, T); c.set_source(g); c.fill(); c.restore()
g = C.RadialGradient(x - 14, y - 16, 3, x, y, 46); g.add_color_stop_rgb(0, 1, .95, .75); g.add_color_stop_rgb(.5, .85, .63, .27); g.add_color_stop_rgb(1, .4, .26, .07); c.new_path(); c.arc(x, y, 46, 0, T); c.set_source(g); c.fill()
# the dice, a face each, lit from above
for v in range(1, 7):
	x0, y0, d = 900 + (v - 1) * 186 + 6, 1560, 174; rr(x0, y0, d, d, 30); g = C.LinearGradient(x0, y0, x0 + d * .6, y0 + d); g.add_color_stop_rgb(0, .9, .2, .15); g.add_color_stop_rgb(.55, .74, .08, .06); g.add_color_stop_rgb(1, .46, .03, .03); c.set_source(g); c.fill(); rr(x0 + 9, y0 + 9, d - 18, d - 18, 26); g = C.LinearGradient(x0, y0, x0, y0 + d); g.add_color_stop_rgba(0, 1, 1, 1, .2); g.add_color_stop_rgba(.5, 1, 1, 1, .02); g.add_color_stop_rgba(1, 0, 0, 0, .12); c.set_source(g); c.fill()
	for px, py in {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: PIP[4], 5: PIP[5], 6: PIP[6]}[v]: X, Yy = x0 + d / 2 + px * d * .27, y0 + d / 2 + py * d * .27; g = C.RadialGradient(X, Yy + 5, 3, X, Yy, 17); g.add_color_stop_rgb(0, 1, .99, .94); g.add_color_stop_rgb(.8, .88, .84, .75); g.add_color_stop_rgb(1, .5, .3, .25); c.new_path(); c.arc(X, Yy, 16.5, 0, T); c.set_source(g); c.fill()
a = np.frombuffer(bytes(sf.get_data()), np.uint8).reshape(S, S, 4).astype(np.float32) / 255; al = a[..., 3:]; rgb = np.where(al > .004, a[..., :3] / np.maximum(al, .004), 0)
# wear on the cards: thumbs, corners, a crease here and there
rn = np.random.default_rng(3); nz = lambda f, s=S: cv2.resize(rn.random((max(2, s // f), max(2, s // f))).astype(np.float32), (s, s), interpolation=cv2.INTER_CUBIC); H = 5 * CH; w = np.ones((S, S), np.float32); w[:H] -= (.1 * np.clip(nz(40) - .45, 0, 1) + .07 * (nz(4) - .5) + .05 * (nz(2) - .5))[:H]
for i in range(13):
	for s in range(5): yy, xx = np.mgrid[0:CH, 0:CW]; e = np.minimum(np.minimum(xx, CW - 1 - xx), np.minimum(yy, CH - 1 - yy)); w[s * CH:(s + 1) * CH, i * CW:(i + 1) * CW] -= np.clip(1 - e / 16, 0, 1) ** 2 * .22 * nz(9, 256)[:CH, :CW] if s < 4 or i == 0 else 0
rgb *= w[..., None]; rgb[:H] *= 1 - (1 - np.array([.8, .93, 1.])) * (np.clip(nz(60)[:H] - .5, 0, 1) * .5)[..., None]
cv2.imwrite(O + '/casino.webp', (np.dstack([rgb, al]).clip(0, 1) * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
# felt, seamless: fibres every way, a nap brushed one way, worn by elbows
def tile(n, f): return cv2.resize(np.pad(n, 2, mode='wrap'), None, fx=f, fy=f, interpolation=cv2.INTER_CUBIC)[2 * f:-2 * f, 2 * f:-2 * f]
N = 512; g = .5 + .16 * (rn.random((N, N)) - .5) + .1 * (tile(rn.random((N // 4, N // 4)).astype(np.float32), 4) - .5) + .1 * (tile(rn.random((N // 64, N // 64)).astype(np.float32), 64) - .5); fb = np.zeros((N, N), np.float32)
for i in range(5200): p = rn.random(2) * N; t = rn.normal(.3, .9); q = p + np.array([np.cos(t), np.sin(t)]) * rn.uniform(4, 15); v = float(rn.normal(0, .045)); [cv2.line(fb, (int(p[0] + dx), int(p[1] + dy)), (int(q[0] + dx), int(q[1] + dy)), v, 1, cv2.LINE_AA) for dx in (0, -N, N) for dy in (0, -N, N)]
g = np.clip(g + fb, 0, 1); cv2.imwrite(O + '/felt.webp', (np.dstack([g] * 3) * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 88])
yy, xx = np.mgrid[0:128, 0:512] / 128.; b = tile(rn.random((16, 8)).astype(np.float32), 1); lo = cv2.resize(np.pad(rn.random((16, 8)).astype(np.float32), 2, mode='wrap'), (12 * 64, 20 * 8), interpolation=cv2.INTER_CUBIC)[16:144, 128:640]; fi = cv2.resize(np.pad(rn.random((128, 16)).astype(np.float32), ((0, 0), (2, 2)), mode='wrap'), (20 * 32, 128), interpolation=cv2.INTER_CUBIC)[:, 64:576]; g = .45 + .3 * np.sin((yy * 5 + lo * 3.) * 6.283) * .4 + .35 * (fi - .5); g = np.clip(g, .05, 1)[..., None]; cv2.imwrite(O + '/walnut.webp', (np.clip(np.array([.1, .19, .4]) * (g * 1.7 + .08), 0, 1) * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
