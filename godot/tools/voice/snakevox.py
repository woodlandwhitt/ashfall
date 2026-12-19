#!/usr/bin/env python3
# Build 73: Shelby's and Ian's voices (Sssweethearts, tools/story/story73.mjs). Kokoro reads each line in a voice of
# their own (kgen.py's way: two of its voices blended, a pace, the line's mood), from the text with its written hiss
# taken out ("Ssso" -> "So": Kokoro spells a run of s's out). Then the hiss is put back where a snake would put it:
# every s, sh and z in the reading (found as frames whose sound is mostly above 4.5 kHz) is drawn out, the extra
# made of noise with that sound's own spectrum and faded in and out of it, so it hisses in the same voice.
# Same file names as gen.py and kgen.py (voice/<who>/<key>.ogg), so the game needs nothing new.
#   python3 snakevox.py GODOT_DIR MODEL_DIR [--only who,who] [--force]
import json, sys, os, re, io, subprocess
import numpy as np
import soundfile as sf

GD, MDIR = sys.argv[1], sys.argv[2]
ONLY = None
FORCE = "--force" in sys.argv
for i, a in enumerate(sys.argv):
	if a == "--only":
		ONLY = set(sys.argv[i + 1].split(","))
HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv = [sys.argv[0], os.path.join(HERE, "lines.json"), os.path.join(HERE, "f0.json"), os.path.join(GD, "voice")]
sys.path.insert(0, HERE)
import gen  # noqa: E402

# [voice, second voice, blend, pace, lang, ffmpeg colour]
CAST = {
	"sn_shelby": ["af_heart", "af_bella", 0.62, 0.95, "en-us", "asetrate=22050*1.02,aresample=22050,atempo=0.98"],
	"sn_ian": ["am_puck", "am_michael", 0.55, 0.96, "en-us", "asetrate=22050*0.97,aresample=22050,atempo=1.03"],
}
STRETCH = 1.5            # each hiss drawn out to this many times again its own length
MAX_ADD = 0.24           # but by no more than this (seconds)

def unhiss(t):
	t = re.sub(r"([sS])[sS]{2,}", r"\1", t)            # Ssshelby, yesss
	t = re.sub(r"\b([sS])s(?=[a-z])", r"\1", t)         # ssmell
	return t.replace("vissitor", "visitor").replace("Vissitor", "Visitor")

def lines():
	S = json.load(open(os.path.join(GD, "data/story.json")))
	out = []
	def strs(o, acc):
		if isinstance(o, dict):
			if o.get("type") == "Literal" and isinstance(o.get("value"), str):
				acc.append(o["value"])
			for v in o.values():
				strs(v, acc)
		elif isinstance(o, list):
			for v in o:
				strs(v, acc)
	for who in CAST:
		for nk, n in S["dialogue"].get(who, {}).get("nodes", {}).items():
			s = n.get("say")
			acc = [s] if isinstance(s, str) else []
			if not isinstance(s, str) and s is not None:
				strs(s, acc)
			for x in acc:
				if len(x) > 8 and re.search(r"[A-Za-z]{2}.*\s", x):
					out.append((who, x))
	return out

def stft(x, n, hop):
	w = np.hanning(n)
	frames = [x[i:i + n] * w for i in range(0, len(x) - n, hop)]
	return np.array([np.fft.rfft(f) for f in frames])

def hiss(audio, sr):
	n, hop = 512, 128
	X = stft(audio, n, hop)
	mag = np.abs(X) ** 2
	f = np.fft.rfftfreq(n, 1.0 / sr)
	hi = mag[:, (f > 4500) & (f < 11000)].sum(1)
	tot = mag.sum(1) + 1e-12
	rms = np.sqrt(tot)
	loud = rms > rms.max() * 0.03
	sib = (hi / tot > 0.55) & loud
	# runs of hissing frames, at least 4 long (about 20 ms)
	runs = []
	i = 0
	while i < len(sib):
		if sib[i]:
			j = i
			while j < len(sib) and sib[j]:
				j += 1
			if j - i >= 4:
				runs.append((i, j))
			i = j
		else:
			i += 1
	if not runs:
		return audio, 0
	out = []
	last = 0
	rng = np.random.default_rng(len(audio))
	fade = int(0.012 * sr)
	for a, b in runs:
		s0, s1 = a * hop, b * hop + n
		mid = (s0 + s1) // 2
		if mid - fade < last + fade or mid + fade > len(audio):
			continue
		add = int(min(MAX_ADD * sr, (s1 - s0) * STRETCH))
		# noise with the hiss's own spectrum and loudness
		spec = np.sqrt(mag[a:b].mean(0))
		m = add + 2 * fade
		k = int(np.ceil(m / hop)) + 4
		Y = spec[None, :] * np.exp(1j * rng.uniform(0, 2 * np.pi, (k, len(spec))))
		w = np.hanning(n)
		ext = np.zeros(k * hop + n)
		norm = np.zeros(k * hop + n)
		for q in range(k):
			ext[q * hop:q * hop + n] += np.fft.irfft(Y[q], n) * w
			norm[q * hop:q * hop + n] += w * w
		ext = ext / np.maximum(norm, 1e-3)
		ext = ext[n:n + m] if len(ext) >= n + m else np.pad(ext, (0, n + m - len(ext)))[n:n + m]
		ref = np.sqrt(np.mean(audio[s0:s1] ** 2)) + 1e-9
		ext *= ref / (np.sqrt(np.mean(ext ** 2)) + 1e-9)
		# a slight swell and fall over the drawn-out part, the way a hiss is said
		ext *= 0.85 + 0.25 * np.sin(np.linspace(0, np.pi, m))
		head = audio[last:mid].copy()
		tail_start = mid
		r = np.linspace(0, 1, fade)
		ext[:fade] = ext[:fade] * r + audio[mid - fade:mid] * (1 - r) if mid - fade >= 0 else ext[:fade]
		ext[-fade:] = ext[-fade:] * (1 - r) + audio[mid:mid + fade] * r if mid + fade <= len(audio) else ext[-fade:]
		out.append(head[:-fade] if len(head) > fade else head)
		out.append(ext)
		last = tail_start + fade
	out.append(audio[last:])
	return np.concatenate(out), len(runs)

kk = None
styles = {}
def work(who, text):
	global kk
	path = os.path.join(GD, "voice", who, gen.key(text) + ".ogg")
	if os.path.exists(path) and not FORCE:
		return 0
	t = unhiss(gen.spoken(text))
	if not re.search(r"[A-Za-z]{2}", t):
		return 0
	if kk is None:
		from kokoro_onnx import Kokoro
		kk = Kokoro(os.path.join(MDIR, "kokoro-v1.0.onnx"), os.path.join(MDIR, "voices-v1.0.bin"))
	a, b, w, pace, lang, fx = CAST[who]
	key = (a, b, w)
	if key not in styles:
		styles[key] = kk.get_voice_style(a) * w + kk.get_voice_style(b) * (1.0 - w)
	md_name = gen.mood(t)
	md = gen.MOODS[md_name]
	speed = max(0.6, min(1.4, pace / md[0]))
	audio, sr = kk.create(t, voice=styles[key], speed=speed, lang=lang)
	audio, nh = hiss(np.asarray(audio, dtype=np.float64), sr)
	pad = np.zeros(int(sr * 0.08))
	audio = np.concatenate([pad, audio, pad]).astype(np.float32)
	buf = io.BytesIO()
	sf.write(buf, audio, sr, format="WAV", subtype="PCM_16")
	os.makedirs(os.path.dirname(path), exist_ok=True)
	chain = ["aresample=22050"] + [x for x in (md[2], fx) if x]
	af = ",".join(chain) + "," + ("loudnorm=I=-17:TP=-1.5:LRA=9" if md_name != "sad" else "loudnorm=I=-19:TP=-1.5:LRA=9")
	p = subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "wav", "-i", "pipe:0", "-af", af, "-ac", "1", "-ar", "22050",
		"-c:a", "libvorbis", "-q:a", "3", path], input=buf.getvalue())
	print("%s %s hisses %d  %s" % (who, gen.key(text), nh, t[:60]), flush=True)
	return 1 if p.returncode == 0 else 0

if __name__ == "__main__":
	jobs = [j for j in lines() if ONLY is None or j[0] in ONLY]
	n = sum(work(w, t) for w, t in jobs)
	print("voiced", n, "of", len(jobs))
