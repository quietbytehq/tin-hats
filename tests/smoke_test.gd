extends SceneTree
## Loads the main scene and checks the project identity.
## Run with: godot --headless --path . -s tests/smoke_test.gd


func _initialize() -> void:
	var failures: Array[String] = []
	if ProjectSettings.get_setting("application/config/name") != "Tin Hats":
		failures.append("project name is not Tin Hats")
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		failures.append("main scene failed to load")
	else:
		var node := scene.instantiate()
		root.add_child(node)
		await process_frame
		if node.get_child_count() == 0:
			failures.append("main scene built no interface")
	for failure in failures:
		printerr("FAIL: ", failure)
	print("smoke test: ", "ok" if failures.is_empty() else "FAILED")
	quit(0 if failures.is_empty() else 1)
