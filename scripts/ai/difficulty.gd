class_name Difficulty
extends RefCounted
## Settings for the computer-controlled commander. Values are provisional
## and meant to be tuned by play-testing.

var id := "normal"
var display_name := "Normal"
## Seconds the commander stays ducked between attacks.
var duck_min := 2.4
var duck_max := 3.8
## Seconds standing and aiming before the first shot.
var aim_time := 0.7
var burst := 5
## Chance that each round hits an exposed target.
var accuracy := 0.5
var troop_accuracy_scale := 1.0
## Multiplies the damage of the commander and his troops.
var damage_scale := 1.0
var energy_scale := 0.9
## Seconds between deployment decisions.
var think_interval := 2.6
var defender_share := 0.3
## Seconds the player must stand exposed before the commander pops up to
## punish it, cutting his wait short.
var reaction := 0.7
## Damage taken while standing that makes the commander duck early.
## Zero means he never ducks early.
var flinch_damage := 35.0
var relocates := false
## Sends troops to the lane where the player is strongest.
var counters_lanes := true


static func recruit() -> Difficulty:
	var d := Difficulty.new()
	d.id = "recruit"
	d.display_name = "Recruit"
	d.duck_min = 3.4
	d.duck_max = 5.2
	d.aim_time = 1.0
	d.burst = 4
	d.accuracy = 0.38
	d.troop_accuracy_scale = 0.8
	d.damage_scale = 0.8
	d.energy_scale = 0.7
	d.think_interval = 3.4
	d.defender_share = 0.15
	d.flinch_damage = 70.0
	d.reaction = 1.3
	d.counters_lanes = false
	return d


static func normal() -> Difficulty:
	return Difficulty.new()


static func veteran() -> Difficulty:
	var d := Difficulty.new()
	d.id = "veteran"
	d.display_name = "Veteran"
	d.duck_min = 1.5
	d.duck_max = 2.6
	d.aim_time = 0.5
	d.burst = 6
	d.accuracy = 0.7
	d.troop_accuracy_scale = 1.3
	d.damage_scale = 1.4
	d.energy_scale = 1.25
	d.think_interval = 1.4
	d.defender_share = 0.35
	d.relocates = true
	d.flinch_damage = 25.0
	d.reaction = 0.45
	return d


static func by_index(index: int) -> Difficulty:
	match index:
		0:
			return recruit()
		2:
			return veteran()
	return normal()
