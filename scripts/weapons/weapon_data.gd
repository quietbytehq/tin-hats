class_name WeaponData
extends Resource
## Static description of one weapon. Balance values are provisional.

@export var id := ""
@export var display_name := ""
@export var role := ""
@export var damage := 20.0
@export var rounds_per_minute := 480.0
@export var magazine_size := 30
@export var reload_time := 1.8
@export var automatic := true
## Resting cone half-angle in degrees.
@export var spread_degrees := 0.5
@export var spread_per_shot := 0.15
@export var spread_max := 2.5
## Degrees of bloom recovered per second.
@export var spread_recovery := 4.0
@export var zoom_fov := 45.0
@export var zoom_spread_scale := 0.6
## Camera kick per shot, in degrees.
@export var recoil := 0.35
@export var head_multiplier := 2.0
@export var range_full := 40.0
@export var range_max := 150.0
@export var far_damage_scale := 0.6
@export var sound := "rifle"
@export var barrel_length := 0.45
## Name of the gun model shown in the soldier's hands.
@export var model_name := "AK"
@export var scoped := false


func shot_interval() -> float:
	return 60.0 / rounds_per_minute


func damage_at(distance: float) -> float:
	if distance <= range_full:
		return damage
	var t: float = clampf((distance - range_full) / maxf(1.0, range_max - range_full), 0.0, 1.0)
	return damage * lerpf(1.0, far_damage_scale, t)
