class_name CharacterLook
extends RefCounted
## How one soldier looks and talks: which wardrobe parts are worn, the
## colours that are not the team's, and the lines said on each occasion.

var id := ""
var display_name := ""
## One-line description shown when choosing a commander.
var blurb := ""
var size := 1.0
## Names of wardrobe meshes in the soldier model to show.
var parts: Array[String] = []
## Which drawn face to wear: assets/faces/<face>_<expression>.svg.
var face := "inf0"
## A generated character model to use in place of the hand-built soldier
## (a file made by tools/blender/rig_generated.py), or "" for the hand-built one.
var model := ""
## Material name -> colour, for skin, hair and accents.
var colours := {}
## Occasion ("start", "deploy", "kill", "hurt", "taunt", "win", "lose") -> lines.
var lines := {}


func line(occasion: String) -> String:
	var options: Array = lines.get(occasion, [])
	if options.is_empty():
		return ""
	return options[randi() % options.size()]


func face_texture(expression: String) -> Texture2D:
	return load("res://assets/faces/%s_%s.svg" % [face, expression])
