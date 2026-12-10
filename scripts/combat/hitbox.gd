class_name Hitbox
extends StaticBody3D
## A shootable collider. Forwards hits to `target.take_hit(damage, zone, point)`,
## which returns a Dictionary describing what happened.

var target: Node
var zone := "body"


static func make(target_node: Node, shape: Shape3D, layer: int, zone_name: String = "body") -> Hitbox:
	var box := Hitbox.new()
	box.target = target_node
	box.zone = zone_name
	box.collision_layer = layer
	box.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	box.add_child(collider)
	return box


func hit(damage: float, point: Vector3, head_multiplier: float) -> Dictionary:
	if target == null or not target.has_method("take_hit"):
		return {}
	var final_damage: float = damage * (head_multiplier if zone == "head" else 1.0)
	var result: Dictionary = target.call("take_hit", final_damage, zone, point)
	return result


func set_enabled(enabled: bool) -> void:
	var collider := get_child(0) as CollisionShape3D
	collider.set_deferred("disabled", not enabled)
