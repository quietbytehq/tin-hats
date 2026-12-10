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

static var _materials: Dictionary = {}


## Drops cached materials. Tests call this before quitting.
static func clear_cache() -> void:
	_materials.clear()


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
