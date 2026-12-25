extends "res://tests/duel_test.gd"
## Reuse every duel assertion, including the unattended Normal match.
func _new_duel(difficulty_index: int) -> Duel:
	var scene: PackedScene = load("res://scenes/scrapyard.tscn")
	var duel: Duel = scene.instantiate()
	duel.persist = false
	duel.auto_start = difficulty_index
	root.add_child(duel)
	await _frames(5)
	return duel
