class_name WeaponLibrary
## The three starter weapon types for the phase 1 combat slice.
## Names come from the blueprint's weapon table; numbers are provisional.


static func rifle() -> WeaponData:
	var w := WeaponData.new()
	w.id = "raptor"
	w.display_name = "Raptor"
	w.role = "Assault rifle"
	w.damage = 22.0
	w.rounds_per_minute = 520.0
	w.magazine_size = 30
	w.reload_time = 1.7
	w.automatic = true
	w.spread_degrees = 0.35
	w.spread_per_shot = 0.16
	w.spread_max = 1.9
	w.spread_recovery = 5.0
	w.zoom_fov = 42.0
	w.zoom_spread_scale = 0.55
	w.recoil = 0.28
	w.sound = "rifle"
	w.barrel_length = 0.42
	return w


static func machine_gun() -> WeaponData:
	var w := WeaponData.new()
	w.id = "rhino"
	w.display_name = "Rhino"
	w.role = "Machine gun"
	w.damage = 15.0
	w.rounds_per_minute = 820.0
	w.magazine_size = 100
	w.reload_time = 3.4
	w.automatic = true
	w.spread_degrees = 0.9
	w.spread_per_shot = 0.11
	w.spread_max = 3.2
	w.spread_recovery = 3.0
	w.zoom_fov = 50.0
	w.zoom_spread_scale = 0.75
	w.recoil = 0.2
	w.head_multiplier = 1.5
	w.sound = "mg"
	w.barrel_length = 0.6
	w.model_name = "SMG"
	return w


static func sniper() -> WeaponData:
	var w := WeaponData.new()
	w.id = "eagle"
	w.display_name = "Eagle"
	w.role = "Sniper rifle"
	w.damage = 130.0
	w.rounds_per_minute = 46.0
	w.magazine_size = 5
	w.reload_time = 2.6
	w.automatic = false
	w.spread_degrees = 1.6
	w.spread_per_shot = 0.0
	w.spread_max = 1.6
	w.spread_recovery = 6.0
	w.zoom_fov = 14.0
	w.zoom_spread_scale = 0.02
	w.recoil = 1.6
	w.head_multiplier = 2.5
	w.range_full = 150.0
	w.range_max = 300.0
	w.sound = "sniper"
	w.barrel_length = 0.85
	w.model_name = "Sniper"
	w.scoped = true
	return w


static func starter_set() -> Array[WeaponData]:
	return [rifle(), machine_gun(), sniper()]
