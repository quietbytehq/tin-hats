class_name TroopLibrary
## The two deployable troop types for phase 2.


static func infantry() -> TroopData:
	var t := TroopData.new()
	t.id = "infantry"
	t.display_name = "Infantry"
	t.cost = 50
	t.max_health = 80.0
	t.max_armour = 20.0
	t.protection = 0.2
	t.damage = 11.0
	t.burst = 3
	t.cycle_time = 2.4
	t.accuracy = 0.65
	t.attack_range = 22.0
	t.speed = 3.4
	t.advances = true
	return t


static func defender() -> TroopData:
	var t := TroopData.new()
	t.id = "defender"
	t.display_name = "Defender"
	t.cost = 75
	t.max_health = 200.0
	t.max_armour = 120.0
	t.protection = 0.5
	t.damage = 9.0
	t.burst = 2
	t.cycle_time = 3.0
	t.accuracy = 0.45
	t.attack_range = 17.0
	t.speed = 2.6
	t.advances = false
	t.has_shield = true
	t.body_scale = 1.05
	return t


static func by_id(id: String) -> TroopData:
	if id == "defender":
		return defender()
	return infantry()


static func all() -> Array[TroopData]:
	return [infantry(), defender()]
