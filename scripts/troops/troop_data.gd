class_name TroopData
extends Resource
## Static description of one deployable troop type. Values are provisional.

@export var id := ""
@export var display_name := ""
## Command Energy needed to deploy.
@export var cost := 50
@export var max_health := 80.0
@export var max_armour := 0.0
@export_range(0.0, 1.0) var protection := 0.0
@export var damage := 7.0
@export var burst := 3
@export var burst_spacing := 0.14
## Seconds ducked between bursts.
@export var cycle_time := 2.4
@export var aim_time := 0.45
## Hit chance against an exposed target at close range.
@export var accuracy := 0.55
@export var attack_range := 22.0
@export var speed := 3.4
## Pushes past the centre line once its lane is clear.
@export var advances := true
## Seconds to hold the first cover before pushing on.
@export var first_hold := 5.0
@export var has_shield := false
@export var body_scale := 0.92
