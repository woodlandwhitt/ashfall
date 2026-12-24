// Build 108: how a wall was put up. The scans gave every wall in the valley the same yard of rust or concrete, over and
// over, with no sheet, no joint and no nail in it. This works out the sheets of a tin wall and the pours of a concrete one:
// each its own age, the lap of one on the next, the screws and what's run down from them, rust climbing from the foot.
vec3 put_up(int sl, vec2 uv, vec3 n, vec3 ax, vec3 bx, vec3 c, float far, float k, inout vec3 nw, inout float ro) {
	if (abs(n.y) > 0.5) { return c; }
	if (sl == 2 || sl == 10) {
		float x = uv.x / 0.92;
		float i = floor(x);
		float y = uv.y / 2.3 + nz_hash1(vec2(i, 5.0)) * 0.7;
		vec2 id = vec2(i, floor(y));
		float h = nz_hash1(id + 3.0);
		float t = sl == 2 ? nz_hash1(id + 11.0) : 0.5;      // (the plant's tanks are all of one plate)
		float fx = fract(x) * 0.92;
		float fy = fract(y) * 2.3;
		float l = dot(c, vec3(0.3, 0.55, 0.15));
		// weathered zinc; a painted sheet off something else; one rusted right through. (the scan's own rust is dark and
		// everywhere: most of it is let go, and comes back where rust would be)
		float sr = clamp((c.r - c.b) / max(c.r, 0.02), 0.0, 1.0);
		sr = smoothstep(0.25, 0.7, sr);
		float gl = mix(l, 0.2 + 0.35 * l, sr * 0.75);
		vec3 own = mix(vec3(0.98, 0.985, 0.97), clamp(c / max(l, 0.02), 0.3, 2.0), 0.75 * (1.0 - sr));
		vec3 z = own * gl * (0.8 + 0.4 * h);
		if (t < 0.09) { z = gl * vec3(0.62, 0.86, 0.8); }
		else if (t < 0.16) { z = gl * vec3(1.3, 0.98, 0.6); }
		else if (t < 0.3) { z = mix(gl * vec3(0.92, 0.66, 0.5), vec3(0.17, 0.085, 0.05), 0.4); }
		z = mix(z, vec3(0.2, 0.095, 0.05) * (0.7 + l), sr * (0.22 + 0.45 * nz_hash1(id + 17.0)));
		// rust up from its foot and down from its head, ragged with the corrugation
		float rg = texture(gfx_fbm, vec2(uv.x * 0.21, uv.y * 0.035) + h).r;
		float foot = smoothstep(0.62, 0.0, fy + (rg - 0.5) * 1.5) + 0.7 * smoothstep(0.28, 0.0, 2.3 - fy + (rg - 0.5) * 0.8);
		float ru = clamp(foot, 0.0, 1.0) * (0.35 + 0.65 * nz_hash1(id + 23.0)) * k;
		z = mix(z, vec3(0.19, 0.082, 0.036) * (0.45 + 1.6 * l), ru * 0.85);
		ro = mix(ro, 0.95, ru);
		// the lap: the next sheet's edge, its shade, and the shade under the sheet above
		float near = 1.0 - far;
		z *= 1.0 - 0.55 * near * smoothstep(0.016, 0.0, fx) - 0.25 * smoothstep(0.05, 0.0, fx);
		z *= 1.0 + 0.3 * near * smoothstep(0.014, 0.0, 0.92 - fx);
		z *= 1.0 - 0.5 * smoothstep(0.05, 0.0, 2.3 - fy);
		// screws along the battens, each with its own tear of rust
		vec2 g = vec2((fract(fx / 0.23) - 0.5) * 0.23, (fract((fy + 0.1) / 0.75) - 0.5) * 0.75);
		float tear = smoothstep(0.012, 0.0, abs(g.x)) * smoothstep(-0.24, 0.0, g.y) * step(g.y, 0.0) * step(0.45, nz_hash1(floor(vec2(fx / 0.23, (fy + 0.1) / 0.75)) + id * 7.0));
		z = mix(z, vec3(0.15, 0.06, 0.025), (tear * 0.6 + smoothstep(0.013, 0.008, length(g))) * near * k);
		return z;
	}
	if (sl == 5) {
		// board-marked pours: their joints, the holes of the ties, the wet that's come out of them
		vec2 q = vec2(uv.x / 2.5, uv.y / 1.25);
		vec2 id = floor(q);
		vec2 f = fract(q) * vec2(2.5, 1.25);
		float h = nz_hash1(id + 31.0);
		c *= 0.84 + 0.3 * h;
		vec2 d = min(f, vec2(2.5, 1.25) - f);
		float j = min(d.x, d.y);
		c *= 1.0 - (0.5 * smoothstep(0.012, 0.003, j) + 0.12 * smoothstep(0.06, 0.0, j)) * (1.0 - far);
		float run = texture(gfx_fbm, vec2(uv.x * 0.16, uv.y * 0.012 + h * 0.3)).r;
		float wet = smoothstep(0.5, 0.72, run) * smoothstep(-0.1, 1.1, f.y) * k;
		c = mix(c, c * vec3(0.5, 0.47, 0.43), wet * 0.75);
		vec2 tie = vec2(abs(f.x - 1.25) - 0.75, abs(f.y - 0.625) - 0.3);
		c *= 1.0 - 0.75 * smoothstep(0.022, 0.014, length(tie)) * (1.0 - far);
		float rr = smoothstep(0.02, 0.0, abs(tie.x)) * smoothstep(-0.35, 0.0, f.y - 0.325) * step(f.y, 0.325) * step(0.6, nz_hash1(id + 41.0 + step(1.25, f.x)));
		c = mix(c, vec3(0.2, 0.09, 0.04), rr * 0.55 * k * (1.0 - far));
		return c;
	}
	if (sl == 7 || sl == 16 || sl == 8 || sl == 12) {
		// plaster and brick: long stains from the eaves down
		float run = texture(gfx_fbm, vec2(uv.x * 0.13, uv.y * 0.014)).r;
		c = mix(c, c * vec3(0.6, 0.54, 0.47), smoothstep(0.48, 0.7, run) * 0.6 * k);
	}
	return c;
}
