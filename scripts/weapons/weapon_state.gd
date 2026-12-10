class_name WeaponState
extends RefCounted
## Runtime state of one carried weapon: ammunition, cooldown, reload, bloom.

var data: WeaponData
var ammo := 0
var bloom := 0.0
var _cooldown := 0.0
var _reload_left := 0.0


func _init(weapon: WeaponData) -> void:
	data = weapon
	ammo = weapon.magazine_size


func can_fire() -> bool:
	return ammo > 0 and _cooldown <= 0.0 and _reload_left <= 0.0


func fire() -> void:
	ammo -= 1
	_cooldown = data.shot_interval()
	bloom = minf(bloom + data.spread_per_shot, maxf(0.0, data.spread_max - data.spread_degrees))


func spread() -> float:
	return data.spread_degrees + bloom


func is_reloading() -> bool:
	return _reload_left > 0.0


func reload_fraction() -> float:
	if _reload_left <= 0.0:
		return 0.0
	return 1.0 - _reload_left / data.reload_time


func start_reload() -> bool:
	if is_reloading() or ammo >= data.magazine_size:
		return false
	_reload_left = data.reload_time
	return true


func cancel_reload() -> void:
	_reload_left = 0.0


## Advances timers. Returns true on the frame a reload completes.
func tick(delta: float) -> bool:
	_cooldown = maxf(0.0, _cooldown - delta)
	bloom = move_toward(bloom, 0.0, data.spread_recovery * delta)
	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_reload_left = 0.0
			ammo = data.magazine_size
			return true
	return false
