#!/usr/bin/env python3
# Build 36: the voices again, less robotic. Piper's LibriTTS voice (gen.py) read every line in the same flat,
# clipped way; this voices them with Kokoro (82M parameters, Apache 2.0, github.com/thewh1teagle/kokoro-onnx), a
# far more natural speaker: breath, stress and intonation that follow the sentence. Each character gets a voice of
# their own, blended from two of Kokoro's (American or British, matched to their sex) in their own proportion, at
# their own pace; lines still take the mood of their words (gen.py's MOODS: angry quicker and harder, sad slower and
# softer) and the strange ones keep their effects (the radio's crackle, the Core's machine voice). Same keys as
# gen.py, so the game needs nothing new.
#   python3 kgen.py lines.json f0.json OUT_DIR MODEL_DIR [--only who,who] [--limit n]
import json, sys, os, re, hashlib, subprocess, io, time
import numpy as np
import soundfile as sf

LINES, F0, OUT, MDIR = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
ONLY = None
LIMIT = 0
for i, a in enumerate(sys.argv):
	if a == "--only":
		ONLY = set(sys.argv[i + 1].split(","))
	if a == "--limit":
		LIMIT = int(sys.argv[i + 1])
# gen.py's text handling, moods and cast (it reads its arguments when it loads)
sys.argv = [sys.argv[0], LINES, F0, OUT]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen  # noqa: E402

MALE_US = ["am_michael", "am_fenrir", "am_puck", "am_echo", "am_eric", "am_liam", "am_onyx", "am_adam"]
MALE_GB = ["bm_george", "bm_fable", "bm_lewis", "bm_daniel"]
FEM_US = ["af_heart", "af_bella", "af_nicole", "af_aoede", "af_kore", "af_sarah", "af_nova", "af_sky", "af_jessica", "af_river", "af_alloy"]
FEM_GB = ["bf_emma", "bf_isabella", "bf_alice", "bf_lily"]
# the strange ones: [base voice, second voice, blend, pace, lang]
SPECIAL = {
	"radio": ["am_onyx", "am_eric", 0.7, 0.95, "en-us"],
	"narrator": ["bm_george", "bm_fable", 0.75, 0.92, "en-gb"],
	"core": ["am_echo", "am_onyx", 0.6, 0.95, "en-us"],
	"ferryman": ["am_onyx", "bm_george", 0.7, 0.85, "en-us"],
	"committee": ["am_eric", "am_adam", 0.5, 0.95, "en-us"],
	"mother_hum": ["af_kore", "af_nicole", 0.6, 0.82, "en-us"],
	"gnorl": ["am_puck", "am_echo", 0.6, 1.0, "en-us"],
	"pip": ["af_sky", "af_nova", 0.6, 1.05, "en-us"],
	"overseer": ["af_kore", "bf_emma", 0.7, 0.96, "en-us"],
	"duchess": ["bf_isabella", "bf_emma", 0.7, 0.93, "en-gb"],
	"hollowmouth": ["am_onyx", "am_fenrir", 0.65, 0.72, "en-us"],
	"adelaide": ["bf_emma", "af_heart", 0.62, 0.88, "en-gb"],
	"addie": ["af_sky", "af_nova", 0.55, 1.08, "en-us"],
	"dr_captain": ["bm_lewis", "bm_george", 0.6, 0.88, "en-gb"],
	"dr_folk5": ["af_bella", "bf_isabella", 0.55, 0.92, "en-us"],
	"mm_announcer": ["am_adam", "am_michael", 0.6, 1.06, "en-us"],
}

def profile(who):
	who = gen.ALIAS.get(who, who)
	if who in SPECIAL:
		a, b, w, pace, lang = SPECIAL[who]
		return a, b, w, pace, lang
	h = int(hashlib.md5(who.encode()).hexdigest(), 16)
	fem = who in gen.FEM
	gb = (h >> 4) % 5 == 0
	pool = (FEM_GB if gb else FEM_US) if fem else (MALE_GB if gb else MALE_US)
	a = pool[h % len(pool)]
	b = pool[(h // 7 + 1 + h % (len(pool) - 1)) % len(pool)]
	if b == a:
		b = pool[(pool.index(a) + 1) % len(pool)]
	w = 0.55 + ((h >> 12) % 31) / 100.0
	pace = 0.93 + ((h >> 20) % 13) / 100.0
	return a, b, w, pace, "en-gb" if gb else "en-us"

kk = None
styles = {}
def style(a, b, w):
	key = (a, b, round(w, 3))
	if key not in styles:
		styles[key] = kk.get_voice_style(a) * w + kk.get_voice_style(b) * (1.0 - w)
	return styles[key]

def work(who, text):
	global kk
	out = os.path.join(OUT, who, gen.key(text) + ".ogg")
	t = gen.spoken(text)
	if not re.search(r"[A-Za-z]{2}", t):
		return 0
	if kk is None:
		from kokoro_onnx import Kokoro
		kk = Kokoro(os.path.join(MDIR, "kokoro-v1.0.onnx"), os.path.join(MDIR, "voices-v1.0.bin"))
	a, b, w, pace, lang = profile(who)
	md_name = gen.mood(t) if who not in ("radio", "core", "committee", "ferryman", "narrator", "hollowmouth") else "calm"
	md = gen.MOODS[md_name]
	speed = max(0.6, min(1.4, pace / md[0]))
	audio, sr = kk.create(t, voice=style(a, b, w), speed=speed, lang=lang)
	# a breath of quiet at each end
	pad = np.zeros(int(sr * 0.08), dtype=audio.dtype)
	audio = np.concatenate([pad, audio, pad])
	buf = io.BytesIO()
	sf.write(buf, audio, sr, format="WAV", subtype="PCM_16")
	os.makedirs(os.path.dirname(out), exist_ok=True)
	fx = gen.SPECIAL[who][3] if who in gen.SPECIAL else ""
	chain = ["aresample=22050"] + [f for f in (md[2], fx) if f]
	af = ",".join(chain) + "," + ("loudnorm=I=-17:TP=-1.5:LRA=9" if md_name != "sad" else "loudnorm=I=-19:TP=-1.5:LRA=9")
	p = subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "wav", "-i", "pipe:0", "-af", af, "-ac", "1", "-ar", "22050",
		"-c:a", "libvorbis", "-q:a", "3", out], input=buf.getvalue())
	return 1 if p.returncode == 0 else 0

if __name__ == "__main__":
	jobs = [tuple(x) for x in json.load(open(LINES))]
	if ONLY:
		jobs = [j for j in jobs if j[0] in ONLY]
	jobs.sort(key=lambda j: j[0])
	if LIMIT:
		jobs = jobs[:LIMIT]
	done_path = os.path.join(OUT, ".kdone")
	done = set(open(done_path).read().split()) if os.path.exists(done_path) else set()
	n = 0
	t0 = time.time()
	with open(done_path, "a") as dl:
		for i, (who, text) in enumerate(jobs):
			tag = who + "/" + gen.key(text)
			if tag in done:
				continue
			try:
				n += work(who, text)
			except Exception as e:
				print("fail", who, text[:40], e, flush=True)
				continue
			dl.write(tag + "\n")
			dl.flush()
			if i % 20 == 0:
				print("%d/%d %.0fs" % (i, len(jobs), time.time() - t0), flush=True)
	print("voiced", n)
	json.dump({w: profile(w) for w in sorted(set(j[0] for j in jobs))}, open(os.path.join(OUT, "voices_kokoro.json"), "w"), indent=1)
