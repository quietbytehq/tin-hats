class_name Cast
## The people of Tin Hats: rank-and-file troops, who are each put together a
## little differently, and the named commanders.

const SKIN: Array[String] = ["e8b890", "dba276", "cf9566", "a5724c", "7a5236"]
## While the generated cast is being made, every soldier wears the one
## generated character we have. Set to "" to go back to the hand-built ones.
const GENERATED_STAND_IN := "res://assets/models/cast/generated/barlow.glb"

const HAIR: Array[String] = ["2e1f14", "5b3a1e", "8a5a2b", "c9a15a", "1c1c1e", "a3a3a3", "b5462a"]


static func _pick(options: Array) -> Variant:
	return options[randi() % options.size()]


static func infantry() -> CharacterLook:
	var look := CharacterLook.new()
	look.model = GENERATED_STAND_IN
	look.id = "infantry"
	look.display_name = "Private"
	look.size = randf_range(0.88, 0.97)
	var which := randi() % 10
	look.face = "inf%d" % which
	look.colours["Skin"] = Color(_pick(SKIN))
	# Hair matches the colour drawn into that face.
	look.colours["Hair"] = Color(HAIR[which % HAIR.size()])
	look.parts = [_pick(["Hat_Tin", "Hat_Tin", "Hat_Tin_Tilt", "Hat_Tin_Big"]), "Pack", "Pouches"]
	if randf() < 0.4:
		look.parts.append("Hair_Sideburns")
	look.lines = {
		"deploy": ["On my way, boss!", "Tin hat's on!", "Is it too late to be a cook?", "Charge! ...Carefully!"],
		"kill": ["Got one!", "Did you see that?!", "Mum would be so proud!", "Beginner's luck!"],
		"hurt": ["Ow! Rude!", "That's my good arm!", "Not the hat!"],
		"win": ["We did it!", "Three cheers for us!"],
		"lose": ["Can we go home now?", "I want my mum."],
	}
	return look


static func defender() -> CharacterLook:
	var look := CharacterLook.new()
	look.model = GENERATED_STAND_IN
	look.id = "defender"
	look.display_name = "Defender"
	look.size = randf_range(1.08, 1.14)
	var which := randi() % 3
	look.face = "def%d" % which
	look.colours["Skin"] = Color(_pick(SKIN))
	look.colours["Hair"] = Color(HAIR[(which * 2 + 1) % HAIR.size()])
	look.parts = ["Hat_Heavy", "Vest_Armour", "Shoulder_Pads"]
	look.lines = {
		"deploy": ["Nothing gets past me.", "Hold the line.", "Stand behind me."],
		"kill": ["Sit down.", "Next."],
		"hurt": ["Tickles.", "Is that all?", "Hmph."],
		"win": ["Told you."],
		"lose": ["Hmph."],
	}
	return look


static func for_troop(troop_id: String) -> CharacterLook:
	return defender() if troop_id == "defender" else infantry()


## The commanders the player can choose from.
static func commanders() -> Array[CharacterLook]:
	var barlow := CharacterLook.new()
	barlow.id = "barlow"
	barlow.display_name = "Sergeant \"Biscuit\" Barlow"
	barlow.blurb = "Loud, round, and never far from a cup of tea."
	barlow.size = 1.04
	barlow.face = "barlow"
	barlow.parts = ["Hat_Tin_Tilt", "Belly", "Medals", "Hair_Sideburns", "Pouches"]
	barlow.colours = {"Skin": Color("e6b088"), "Hair": Color("b5562a")}
	barlow.lines = {
		"start": ["Right, you lot! Tea's at four, so be quick!"],
		"kill": ["That's how it's done!", "Put the kettle on!"],
		"hurt": ["Mind the moustache!", "Oi!"],
		"win": ["Biscuits all round!"],
		"lose": ["I blame the tea."],
	}

	var marsh := CharacterLook.new()
	marsh.id = "marsh"
	marsh.display_name = "Captain Dolly Marsh"
	marsh.blurb = "Cool head, sharp tongue, never misses twice."
	marsh.size = 0.98
	marsh.face = "marsh"
	marsh.parts = ["Hat_Beret", "Hair_Back", "Hair_Ponytail", "Scarf", "Bandolier"]
	marsh.colours = {"Skin": Color("c98f62"), "Hair": Color("2a1a12"), "Accent": Color("c8242a")}
	marsh.lines = {
		"start": ["Try to keep up."],
		"kill": ["Next.", "Too slow."],
		"hurt": ["You'll pay for that.", "Really?"],
		"win": ["Too easy."],
		"lose": ["...I was distracted."],
	}

	var whitlock := CharacterLook.new()
	whitlock.id = "whitlock"
	whitlock.display_name = "Professor Whitlock"
	whitlock.blurb = "Terribly polite. Has a formula for everything."
	whitlock.size = 0.96
	whitlock.face = "whitlock"
	whitlock.parts = ["Hat_Peaked", "Epaulettes", "Hair_Sideburns", "Scarf"]
	whitlock.colours = {"Skin": Color("ebbf9c"), "Hair": Color("b9b9b4"), "Accent": Color("d9a428")}
	whitlock.lines = {
		"start": ["Oh dear. Shall we begin?"],
		"kill": ["Terribly sorry!", "Do forgive me!"],
		"hurt": ["I say, steady on!", "My spectacles!"],
		"win": ["By my calculations, we won."],
		"lose": ["Back to the drawing board."],
	}

	var mo := CharacterLook.new()
	mo.id = "mo"
	mo.display_name = "Big Mo"
	mo.blurb = "Built like a shed. Uses about as many words."
	mo.size = 1.12
	mo.face = "mo"
	mo.parts = ["Hat_Bandana", "Eyepatch_Strap", "Bandolier", "Shoulder_Pads"]
	mo.colours = {"Skin": Color("8a5c3c"), "Hair": Color("1c1c1e"), "Accent": Color("e07b1a")}
	mo.lines = {
		"start": ["Mo smash."],
		"kill": ["Ha.", "Bye."],
		"hurt": ["Grr.", "Ow. Mo cross."],
		"win": ["Mo win."],
		"lose": ["Mo nap now."],
	}
	for commander: CharacterLook in [barlow, marsh, whitlock, mo]:
		commander.model = GENERATED_STAND_IN
	return [barlow, marsh, whitlock, mo]


## The Blue commander for each opponent level.
static func enemy_commander(difficulty_id: String) -> CharacterLook:
	var look := CharacterLook.new()
	look.model = GENERATED_STAND_IN
	match difficulty_id:
		"recruit":
			look.id = "pip"
			look.display_name = "Cadet Pip"
			look.size = 0.88
			look.face = "pip"
			look.parts = ["Hat_Tin_Big", "Pack"]
			look.colours = {"Skin": Color("e9b890"), "Hair": Color("c9a15a")}
			look.lines = {
				"start": ["Um... is this thing loaded?"],
				"taunt": ["Sorry! I mean... take that!", "Did I do that?"],
				"hurt": ["Eep!", "Not fair!"],
				"win": ["I won? I WON!"],
				"lose": ["Please don't tell the Major."],
			}
		"veteran":
			look.id = "vex"
			look.display_name = "Colonel Vex"
			look.size = 1.1
			look.face = "vex"
			look.parts = ["Hat_Peaked", "Eyepatch_Strap", "Cigar", "Epaulettes", "Medals", "Vest_Armour"]
			look.colours = {"Skin": Color("d9a57c"), "Hair": Color("3a3a3e"), "Accent": Color("7a1420")}
			look.lines = {
				"start": ["I've eaten bigger armies for breakfast."],
				"taunt": ["Is that your best?", "Sloppy."],
				"hurt": ["Lucky shot.", "Hm."],
				"win": ["Dismissed."],
				"lose": ["Impossible..."],
			}
		_:
			look.id = "grumble"
			look.display_name = "Major Grumble"
			look.size = 1.02
			look.face = "grumble"
			look.parts = ["Hat_Peaked", "Medals", "Epaulettes", "Belly", "Hair_Sideburns"]
			look.colours = {"Skin": Color("eab892"), "Hair": Color("6a4a2a"), "Accent": Color("b02a2a")}
			look.lines = {
				"start": ["You're in my way."],
				"taunt": ["Pathetic!", "Stand still, will you!"],
				"hurt": ["Insolence!", "My medals!"],
				"win": ["As expected."],
				"lose": ["This is going in my report!"],
			}
	return look
