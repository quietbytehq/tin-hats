"""Draws the Tin Hats faces as comic-style line art: one SVG per character
and expression, written to assets/faces. Plain Python, no dependencies.

    python3 tools/make_faces.py

The drawing is 512 x 512 and is wrapped onto the front of the soldier's
head: eyes sit either side of the middle, the 3D nose covers the centre.
Original work for Tin Hats.
"""
import os
import random

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "faces")
INK = "#17131b"
EXPRESSIONS = ["normal", "blink", "shout", "ouch", "happy", "sad"]
HAIR = ["#2e1f14", "#5b3a1e", "#8a5a2b", "#c9a15a", "#1c1c1e", "#a3a3a3", "#b5462a"]
CX = 256
EYE_DX, EYE_Y, RX, RY = 94, 236, 60, 66
MOUTH_Y = 392


def eye(side, style, expression, patch):
	"""side is -1 for the eye on the left of the picture, +1 for the right."""
	cx = CX + side * EYE_DX
	cy = EYE_Y
	if patch and side > 0:
		return (f'<path d="M{cx - 78},{cy - 62} Q{cx},{cy - 86} {cx + 80},{cy - 56} L{cx + 62},{cy + 46} '
			f'Q{cx},{cy + 92} {cx - 62},{cy + 46} Z" fill="{INK}"/>'
			f'<path d="M{cx - 50},{cy - 40} Q{cx - 10},{cy - 58} {cx + 30},{cy - 46}" fill="none" stroke="#4a4652" stroke-width="7" stroke-linecap="round"/>')
	if expression == "blink":
		return f'<path d="M{cx - RX},{cy} Q{cx},{cy + 34} {cx + RX},{cy}" fill="none" stroke="{INK}" stroke-width="11" stroke-linecap="round"/>'
	if expression == "happy":
		return f'<path d="M{cx - RX},{cy + 14} Q{cx},{cy - 52} {cx + RX},{cy + 14}" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
	if expression == "ouch":
		a, b = cx + side * RX * 0.75, cx - side * RX * 0.55
		return (f'<path d="M{a},{cy - 40} L{b},{cy} L{a},{cy + 40}" fill="none" stroke="{INK}" '
			f'stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>')
	# Open eye. The lid line cuts the top off for angry and tired eyes.
	clip = ""
	lid = ""
	outer, inner = cx + side * (RX + 10), cx - side * (RX + 10)
	if style == "angry" or expression == "shout":
		y_out, y_in = cy - RY * 0.95, cy - RY * 0.18
	elif style == "tired":
		y_out, y_in = cy - RY * 0.3, cy - RY * 0.3
	else:
		y_out = y_in = None
	if y_out is not None and not (style == "round" and expression == "shout"):
		name = f"lid{'l' if side < 0 else 'r'}"
		clip = (f'<clipPath id="{name}"><polygon points="{outer},{y_out} {inner},{y_in} '
			f'{inner},{cy + RY + 20} {outer},{cy + RY + 20}"/></clipPath>')
		lid = f'<line x1="{outer}" y1="{y_out}" x2="{inner}" y2="{y_in}" stroke="{INK}" stroke-width="13" stroke-linecap="round"/>'
		group = f'<g clip-path="url(#{name})">'
	else:
		group = "<g>"
	look_y = 8 if expression == "sad" else 2
	px, py = cx - side * 10, cy + look_y
	ry = RY * (1.08 if expression == "shout" else 1.0)
	body = (f'<ellipse cx="{cx}" cy="{cy}" rx="{RX}" ry="{ry}" fill="#ffffff" stroke="{INK}" stroke-width="11"/>'
		f'<circle cx="{px}" cy="{py}" r="{20 if expression == "shout" else 27}" fill="{INK}"/>'
		f'<circle cx="{px - 9}" cy="{py - 11}" r="8" fill="#ffffff"/>')
	lash = ""
	if style == "tired":
		lash = (f'<path d="M{outer - side * 6},{y_out} l{side * 22},{-14}" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>')
	return clip + group + body + "</g>" + lid + lash


def brow(side, style, hair, expression, patch):
	cx = CX + side * EYE_DX
	angle = {"flat": 0, "angry": 20, "worried": -16, "bushy": 9, "thin": -3}[style]
	thick = {"flat": 24, "angry": 30, "worried": 22, "bushy": 42, "thin": 14}[style]
	y = 142
	if expression == "shout":
		angle, y = max(angle, 14), y - 10
	elif expression in ("ouch", "sad"):
		angle = -18
	elif expression == "happy":
		angle, y = min(angle, 0), y - 12
	if patch and side > 0:
		y -= 6
	rot = -side * angle
	length = RX * 2 + 26
	return (f'<rect x="{cx - length / 2}" y="{y - thick / 2}" width="{length}" height="{thick}" rx="{thick * 0.4}" '
		f'fill="{hair}" stroke="{INK}" stroke-width="8" transform="rotate({rot} {cx} {y})"/>')


def mouth(style, expression, lower=0):
	y = MOUTH_Y + lower
	if expression == "shout":
		return (f'<ellipse cx="{CX}" cy="{y + 14}" rx="62" ry="70" fill="#5a1218" stroke="{INK}" stroke-width="11"/>'
			f'<path d="M{CX - 46},{y - 30} Q{CX},{y - 58} {CX + 46},{y - 30} L{CX + 40},{y - 14} Q{CX},{y - 30} {CX - 40},{y - 14} Z" fill="#ffffff"/>'
			f'<ellipse cx="{CX}" cy="{y + 52}" rx="34" ry="22" fill="#e0626a"/>')
	if expression == "ouch":
		style = "grit"
	elif expression == "happy":
		style = "grin"
	elif expression == "sad":
		style = "frown"
	if style == "grin":
		w = 96
		return (f'<path d="M{CX - w},{y - 16} Q{CX},{y - 2} {CX + w},{y - 16} Q{CX + w * 0.8},{y + 62} {CX},{y + 66} '
			f'Q{CX - w * 0.8},{y + 62} {CX - w},{y - 16} Z" fill="#ffffff" stroke="{INK}" stroke-width="11" stroke-linejoin="round"/>'
			f'<path d="M{CX - 78},{y + 22} Q{CX},{y + 34} {CX + 78},{y + 22}" fill="none" stroke="{INK}" stroke-width="5"/>'
			+ "".join(f'<line x1="{CX + d}" y1="{y - 6}" x2="{CX + d}" y2="{y + 58}" stroke="{INK}" stroke-width="4"/>' for d in (-40, 0, 40)))
	if style == "grit":
		w = 92
		return (f'<rect x="{CX - w}" y="{y - 22}" width="{w * 2}" height="58" rx="18" fill="#ffffff" stroke="{INK}" stroke-width="11"/>'
			f'<line x1="{CX - w + 8}" y1="{y + 7}" x2="{CX + w - 8}" y2="{y + 7}" stroke="{INK}" stroke-width="5"/>'
			+ "".join(f'<line x1="{CX + d}" y1="{y - 18}" x2="{CX + d}" y2="{y + 32}" stroke="{INK}" stroke-width="4"/>' for d in (-54, -18, 18, 54)))
	if style == "smile":
		return (f'<path d="M{CX - 84},{y - 6} Q{CX},{y + 56} {CX + 84},{y - 6}" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
			f'<path d="M{CX - 96},{y - 20} q-10,12 4,26 M{CX + 96},{y - 20} q10,12 -4,26" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>')
	if style == "smirk":
		return (f'<path d="M{CX - 66},{y + 16} Q{CX + 16},{y + 30} {CX + 84},{y - 22}" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
			f'<path d="M{CX + 92},{y - 40} q14,14 0,30" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>')
	# frown
	return (f'<path d="M{CX - 74},{y + 30} Q{CX},{y - 26} {CX + 74},{y + 30}" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
		f'<path d="M{CX - 30},{y + 48} Q{CX},{y + 40} {CX + 30},{y + 48}" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>')


def mirrored(path):
	return path + f'<g transform="translate({CX * 2} 0) scale(-1 1)">{path}</g>'


def moustache(style, hair):
	if style == "handlebar":
		half = (f'<path d="M{CX},{340} C{CX + 44},{322} {CX + 92},{372} {CX + 138},{318} '
			f'C{CX + 132},{392} {CX + 60},{392} {CX},{366} Z" fill="{hair}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
			f'<path d="M{CX + 30},{352} q30,18 62,10" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>')
		return mirrored(half)
	if style == "walrus":
		half = (f'<path d="M{CX},{332} C{CX + 60},{316} {CX + 128},{350} {CX + 132},{446} '
			f'C{CX + 100},{424} {CX + 60},{420} {CX},{424} Z" fill="{hair}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
			f'<path d="M{CX + 40},{350} q22,30 20,62 M{CX + 80},{360} q18,26 18,52" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>')
		return mirrored(half)
	return ""


def extras(spec, expression):
	out = ""
	if spec.get("blush"):
		out += mirrored(f'<ellipse cx="{CX + 168}" cy="{336}" rx="40" ry="24" fill="#e8605f" opacity="0.5"/>')
	if spec.get("freckles"):
		out += mirrored("".join(f'<circle cx="{CX + x}" cy="{y}" r="5" fill="#8a4a2a" opacity="0.8"/>' for x, y in ((150, 318), (176, 326), (160, 344))))
	if spec.get("stubble"):
		rng = random.Random(5)
		dots = ""
		for _ in range(70):
			x = rng.uniform(-170, 170)
			y = rng.uniform(380, 492) - abs(x) * 0.25
			if abs(x) < 108 and y < 440:
				continue
			dots += f'<circle cx="{CX + x:.0f}" cy="{y:.0f}" r="3.4" fill="{INK}" opacity="0.55"/>'
		out += dots
	if spec.get("wrinkles"):
		out += mirrored(f'<path d="M{CX + 44},{322} q34,10 62,-6" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round" opacity="0.7"/>')
		out += f'<path d="M{CX - 40},{92} q40,-10 80,0" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round" opacity="0.6"/>'
	if spec.get("scar"):
		x = CX - EYE_DX
		out += (f'<path d="M{x - 34},{120} L{x + 22},{344}" fill="none" stroke="#b84a40" stroke-width="10" stroke-linecap="round"/>'
			+ "".join(f'<line x1="{x - 34 + t * 56 - 14}" y1="{120 + t * 224 + 4}" x2="{x - 34 + t * 56 + 14}" y2="{120 + t * 224 - 4}" stroke="{INK}" stroke-width="4"/>' for t in (0.12, 0.3, 0.75, 0.92)))
	if spec.get("glasses"):
		for side in (-1, 1):
			cx = CX + side * EYE_DX
			out += (f'<circle cx="{cx}" cy="{EYE_Y}" r="84" fill="#ffffff" fill-opacity="0.16" stroke="{INK}" stroke-width="13"/>'
				f'<path d="M{cx - 52},{EYE_Y - 44} q20,-22 50,-26" fill="none" stroke="#ffffff" stroke-width="6" stroke-linecap="round" opacity="0.8"/>'
				f'<line x1="{cx + side * 84}" y1="{EYE_Y - 10}" x2="{cx + side * 170}" y2="{EYE_Y - 30}" stroke="{INK}" stroke-width="11"/>')
		out += f'<path d="M{CX - 12},{EYE_Y - 8} q12,-12 24,0" fill="none" stroke="{INK}" stroke-width="11"/>'
	if spec.get("patch"):
		cx = CX + EYE_DX
		out += (f'<line x1="{cx - 70}" y1="{EYE_Y - 60}" x2="0" y2="{60}" stroke="{INK}" stroke-width="13"/>'
			f'<line x1="{cx + 76}" y1="{EYE_Y - 52}" x2="512" y2="{130}" stroke="{INK}" stroke-width="13"/>')
	return out


def draw(spec, expression):
	hair = spec["hair"]
	patch = spec.get("patch", False)
	parts = [extras({k: v for k, v in spec.items() if k in ("blush", "freckles", "stubble", "wrinkles")}, expression)]
	lower = 34 if spec.get("moustache") == "walrus" else 0
	parts.append(mouth(spec["mouth"], expression, lower))
	parts.append(moustache(spec.get("moustache"), hair))
	for side in (-1, 1):
		parts.append(eye(side, spec.get("eyes", "round"), expression, patch))
	parts.append(extras({k: v for k, v in spec.items() if k in ("scar", "glasses", "patch")}, expression))
	for side in (-1, 1):
		parts.append(brow(side, spec["brows"], hair, expression, patch))
	return ('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">'
		+ "".join(parts) + "</svg>\n")


def cast():
	faces = {
		"barlow": {"hair": "#b5562a", "brows": "bushy", "mouth": "grin", "moustache": "walrus", "blush": True, "wrinkles": True},
		"marsh": {"hair": "#2a1a12", "brows": "thin", "eyes": "tired", "mouth": "smirk"},
		"whitlock": {"hair": "#b9b9b4", "brows": "worried", "mouth": "smile", "moustache": "handlebar", "glasses": True, "wrinkles": True},
		"mo": {"hair": "#1c1c1e", "brows": "angry", "eyes": "angry", "mouth": "grit", "patch": True, "stubble": True},
		"pip": {"hair": "#c9a15a", "brows": "worried", "mouth": "frown", "blush": True, "freckles": True},
		"grumble": {"hair": "#6a4a2a", "brows": "bushy", "eyes": "angry", "mouth": "frown", "moustache": "handlebar", "wrinkles": True},
		"vex": {"hair": "#3a3a3e", "brows": "angry", "eyes": "angry", "mouth": "smirk", "patch": True, "scar": True, "stubble": True},
	}
	rng = random.Random(11)
	for i in range(10):
		spec = {
			"hair": HAIR[i % len(HAIR)],
			"brows": rng.choice(["flat", "flat", "worried", "angry", "bushy"]),
			"eyes": rng.choice(["round", "round", "round", "tired"]),
			"mouth": rng.choice(["grin", "smile", "smile", "smirk", "frown"]),
		}
		if rng.random() < 0.3:
			spec["moustache"] = rng.choice(["handlebar", "walrus"])
		for extra, chance in (("blush", 0.3), ("freckles", 0.25), ("glasses", 0.15), ("stubble", 0.2)):
			if rng.random() < chance:
				spec[extra] = True
		faces[f"inf{i}"] = spec
	for i in range(3):
		faces[f"def{i}"] = {
			"hair": HAIR[(i * 2 + 1) % len(HAIR)], "brows": "angry", "eyes": "angry",
			"mouth": ["frown", "grit", "frown"][i], "stubble": i != 1, "scar": i == 2,
		}
	return faces


def main():
	os.makedirs(OUT, exist_ok=True)
	count = 0
	for name, spec in cast().items():
		for expression in EXPRESSIONS:
			with open(os.path.join(OUT, f"{name}_{expression}.svg"), "w") as handle:
				handle.write(draw(spec, expression))
			count += 1
	print("wrote", count, "faces")


main()
