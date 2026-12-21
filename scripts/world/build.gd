class_name Build
## Helpers for grey-box geometry built from primitive meshes.

const GREEN := Color("7f9442")
const GREEN_DARK := Color("56682b")
const BLUE := Color("3f66d9")
const BLUE_DARK := Color("2b469c")
const SAND := Color("c9b98a")
const GROUND := Color("a8986c")
const SANDBAG := Color("a8946a")
const SKIN := Color("d9a47a")
const METAL := Color("4a4f57")
const WOOD := Color("8a6a45")

const KIT_ENVIRONMENT := "res://assets/models/toon_shooter/environment/%s.gltf"

static var _materials: Dictionary = {}
static var _scenes: Dictionary = {}
static var _textures: Dictionary = {}


## Drops cached materials. Tests call this before quitting.
static func clear_cache() -> void:
	_materials.clear()
	_scenes.clear()
	_textures.clear()


static func material(colour: Color, emission: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [colour.to_html(), emission, unshaded]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.9
	if colour.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = emission
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[key] = mat
	return mat


static func box(size: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _instance(mesh, colour)


static func sphere(radius: float, colour: Color, hemisphere: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius if hemisphere else radius * 2.0
	mesh.is_hemisphere = hemisphere
	mesh.radial_segments = 20
	mesh.rings = 10
	return _instance(mesh, colour)


static func cylinder(radius: float, height: float, colour: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	return _instance(mesh, colour)


static func capsule(radius: float, height: float, colour: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 6
	return _instance(mesh, colour)


static func _instance(mesh: Mesh, colour: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(colour)
	return node


## A solid box with collision on the world layer.
static func solid_box(size: Vector3, colour: Color, layer: int = Layers.WORLD) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.add_child(box(size, colour))
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body


## A tin hat: shallow dome on a wide brim. Origin is at the brim.
static func tin_hat(colour: Color, scale: float = 1.0) -> Node3D:
	var hat := Node3D.new()
	var brim := cylinder(0.27 * scale, 0.025 * scale, colour.darkened(0.12))
	hat.add_child(brim)
	var dome := sphere(0.19 * scale, colour, true)
	dome.scale = Vector3(1.0, 0.75, 1.0)
	hat.add_child(dome)
	return hat


## An environment model from the Toon Shooter Game Kit (Quaternius, CC0).
## `tints` maps material names to replacement colours for this instance.
static func prop(model_name: String, tints: Dictionary = {}) -> Node3D:
	if not _scenes.has(model_name):
		_scenes[model_name] = load(KIT_ENVIRONMENT % model_name)
	var scene: PackedScene = _scenes[model_name]
	var node := scene.instantiate() as Node3D
	if not tints.is_empty():
		tint(node, tints)
	return node


static func tint(node: Node, tints: Dictionary) -> void:
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for item in meshes:
		var mesh_node := item as MeshInstance3D
		for surface in mesh_node.mesh.get_surface_count():
			var original := mesh_node.mesh.surface_get_material(surface) as StandardMaterial3D
			if original == null or not tints.has(original.resource_name):
				continue
			var colour: Color = tints[original.resource_name]
			var key := "tint|%s|%s" % [original.resource_name, colour.to_html()]
			if not _materials.has(key):
				var copy := original.duplicate() as StandardMaterial3D
				copy.albedo_color = colour
				_materials[key] = copy
			mesh_node.set_surface_override_material(surface, _materials[key])


## An invisible wall that stops rounds.
static func blocker(size: Vector3, layer: int = Layers.WORLD) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body


## Sandy ground with a soft mottled pattern and a little surface relief,
## generated from noise so no texture files are needed.
static func ground_material(base: Color, tiles: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	ramp.set_color(0, base.darkened(0.16))
	ramp.set_color(1, base.lightened(0.1))
	ramp.add_point(0.5, base)
	var albedo := NoiseTexture2D.new()
	albedo.width = 512
	albedo.height = 512
	albedo.seamless = true
	albedo.noise = noise
	albedo.color_ramp = ramp
	var bump := NoiseTexture2D.new()
	bump.width = 512
	bump.height = 512
	bump.seamless = true
	bump.as_normal_map = true
	bump.bump_strength = 3.0
	var fine := FastNoiseLite.new()
	fine.frequency = 0.05
	bump.noise = fine
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = albedo
	mat.normal_enabled = true
	mat.normal_texture = bump
	mat.normal_scale = 0.5
	mat.roughness = 0.95
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(tiles, tiles, tiles)
	_textures[base.to_html()] = [albedo, bump]
	return mat


## A soft round glow or puff texture, bright in the middle.
static func blob_texture(inner: Color, outer: Color) -> GradientTexture2D:
	var key := "blob|%s|%s" % [inner.to_html(), outer.to_html()]
	if _textures.has(key):
		return _textures[key]
	var ramp := Gradient.new()
	ramp.set_color(0, inner)
	ramp.set_color(1, outer)
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	_textures[key] = texture
	return texture
