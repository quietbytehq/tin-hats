extends RefCounted
## Archive portrait order. Keys retain Cast IDs, never substitute display names.
const GREEN := ["barlow", "marsh", "whitlock", "mo", "zip", "pickle", "patch", "buzz", "rivet", "nap", "fizz", "dash"]
const BLUE := ["pip", "grumble", "vex", "spark", "echo", "tank", "rook", "dot", "sarge", "glitch", "boom", "pepper"]
const NAMES := ["Barlow", "Dolly", "Whitlock", "Big Mo", "Zip", "Pickle", "Patch", "Buzz", "Rivet", "Nap", "Fizz", "Dash",
	"Pip", "Grumble", "Vex", "Spark", "Echo", "Tank", "Rook", "Dot", "Sarge", "Glitch", "Boom", "Pepper"]

static func portrait(id: String) -> Dictionary:
	var blue := BLUE.has(id)
	var index := BLUE.find(id) if blue else GREEN.find(id)
	if index < 0:
		return {}
	return {"sheet": (2 if blue else 1) + 2 * int(index >= 6), "cell": index % 6,
		"name": NAMES[index + (12 if blue else 0)], "team": int(blue)}
