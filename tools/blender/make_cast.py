"""Builds the Tin Hats soldier: one rigged body, a wardrobe of swappable
parts (hats, faces, kit) and a shared set of animations, exported as one
GLB. Run with Blender's Python module:

    python3 tools/blender/make_cast.py assets/models/cast/soldier.glb

Everything is generated from the numbers in this file, so the cast can be
re-tuned and rebuilt without hand modelling. Original work for Tin Hats.

Blender axes: Z is up, the soldier faces -Y, its left hand is at +X.
"""
import math
import sys

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

OUT = sys.argv[-1] if sys.argv[-1].endswith(".glb") else "soldier.glb"
FPS = 30

# --------------------------------------------------------------------------
# Materials
# --------------------------------------------------------------------------
COLOURS = {
	"Team": (0.36, 0.62, 0.22), "TeamDark": (0.22, 0.34, 0.18), "Hat": (0.30, 0.52, 0.20),
	"Skin": (0.93, 0.72, 0.56), "Hair": (0.30, 0.20, 0.12), "EyeWhite": (0.97, 0.97, 0.95),
	"Pupil": (0.05, 0.05, 0.06), "Mouth": (0.22, 0.07, 0.07), "Teeth": (0.98, 0.97, 0.92),
	"Tongue": (0.86, 0.35, 0.38), "Boot": (0.17, 0.13, 0.11), "Glove": (0.32, 0.26, 0.2),
	"Leather": (0.50, 0.36, 0.2), "Metal": (0.62, 0.64, 0.68), "Armour": (0.30, 0.33, 0.38),
	"Accent": (0.80, 0.18, 0.16), "Gold": (0.95, 0.76, 0.22), "Black": (0.06, 0.06, 0.07),
	"Cheek": (0.96, 0.55, 0.52), "Scar": (0.80, 0.48, 0.44), "Cigar": (0.42, 0.26, 0.14),
	"Ember": (1.0, 0.45, 0.1),
}
_materials = {}


def material(name):
	if name not in _materials:
		mat = bpy.data.materials.new(name)
		mat.use_nodes = True
		bsdf = mat.node_tree.nodes.get("Principled BSDF")
		r, g, b = COLOURS[name]
		# The table holds screen colours; Blender wants linear light.
		lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in (r, g, b)]
		bsdf.inputs["Base Color"].default_value = (lin[0], lin[1], lin[2], 1.0)
		bsdf.inputs["Roughness"].default_value = 0.35 if name in ("Metal", "Gold", "Armour") else 0.75
		bsdf.inputs["Metallic"].default_value = 0.6 if name in ("Metal", "Gold") else 0.0
		_materials[name] = mat
	return _materials[name]


# --------------------------------------------------------------------------
# Shapes. Each returns (verts, faces); parts are (verts, faces, material, bone).
# --------------------------------------------------------------------------
def _spow(c, k):
	return math.copysign(abs(c) ** k, c)


def blob(centre, size, k=1.0, seg=18, rings=10, taper=0.0, floor=None, rot=None):
	"""A soft rounded shape. k below 1 makes it boxier. floor flattens
	everything below that height (in -1..1) for domes and caps."""
	verts = []
	for i in range(rings + 1):
		phi = math.pi * i / rings
		for j in range(seg):
			theta = 2.0 * math.pi * j / seg
			x = _spow(math.sin(phi) * math.cos(theta), k)
			y = _spow(math.sin(phi) * math.sin(theta), k)
			z = _spow(math.cos(phi), k)
			if floor is not None and z < floor:
				z = floor
			scale = 1.0 + taper * z
			v = Vector((x * scale * size[0] / 2, y * scale * size[1] / 2, z * size[2] / 2))
			verts.append(v)
	faces = []
	for i in range(rings):
		for j in range(seg):
			a = i * seg + j
			b = i * seg + (j + 1) % seg
			c = (i + 1) * seg + (j + 1) % seg
			d = (i + 1) * seg + j
			if i == 0:
				faces.append((d, c, a))
			elif i == rings - 1:
				faces.append((d, b, a))
			else:
				faces.append((d, c, b, a))
	return _place(verts, faces, centre, rot)


def tube(centre, r1, r2, depth, seg=18, rot=None, squash=1.0):
	"""A cylinder or cone along Z: r1 at the bottom, r2 at the top."""
	verts = []
	for z, r in ((-depth / 2, r1), (depth / 2, r2)):
		for j in range(seg):
			t = 2.0 * math.pi * j / seg
			verts.append(Vector((math.cos(t) * r, math.sin(t) * r * squash, z)))
	verts.append(Vector((0, 0, -depth / 2)))
	verts.append(Vector((0, 0, depth / 2)))
	faces = []
	for j in range(seg):
		n = (j + 1) % seg
		faces.append((j, n, seg + n, seg + j))
		faces.append((2 * seg, n, j))
		faces.append((2 * seg + 1, seg + j, seg + n))
	return _place(verts, faces, centre, rot)


def ring(centre, radius, thickness, seg=20, sides=8, rot=None, squash=1.0):
	"""A torus lying in the XY plane."""
	verts = []
	for i in range(seg):
		a = 2.0 * math.pi * i / seg
		for j in range(sides):
			b = 2.0 * math.pi * j / sides
			r = radius + thickness * math.cos(b)
			verts.append(Vector((math.cos(a) * r, math.sin(a) * r * squash, thickness * math.sin(b))))
	faces = []
	for i in range(seg):
		for j in range(sides):
			a = i * sides + j
			b = ((i + 1) % seg) * sides + j
			c = ((i + 1) % seg) * sides + (j + 1) % sides
			d = i * sides + (j + 1) % sides
			faces.append((a, b, c, d))
	return _place(verts, faces, centre, rot)


def _place(verts, faces, centre, rot):
	m = Euler([math.radians(a) for a in rot], "XYZ").to_matrix() if rot else Matrix.Identity(3)
	c = Vector(centre)
	return [m @ v + c for v in verts], faces


def part(shape, mat, bone):
	return (shape[0], shape[1], mat, bone)


def mirror(p):
	"""The same part on the other side, with left and right bones swapped."""
	verts, faces, mat, bone = p
	if bone.endswith("L"):
		bone = bone[:-1] + "R"
	elif bone.endswith("R"):
		bone = bone[:-1] + "L"
	return ([Vector((-v.x, v.y, v.z)) for v in verts], [tuple(reversed(f)) for f in faces], mat, bone)


def both(p):
	return [p, mirror(p)]


def turned(parts, pivot, rot):
	"""Rotates finished parts about a point, for tilting hats."""
	m = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()
	c = Vector(pivot)
	return [([m @ (v - c) + c for v in verts], faces, mat, bone) for verts, faces, mat, bone in parts]


# --------------------------------------------------------------------------
# Skeleton
# --------------------------------------------------------------------------
BONES = [
	# name, parent, head, tail
	("Root", None, (0, 0, 0), (0, 0, 0.12)),
	("Hips", "Root", (0, 0, 0.50), (0, 0, 0.62)),
	("Torso", "Hips", (0, 0, 0.62), (0, 0, 0.98)),
	("Head", "Torso", (0, 0, 1.00), (0, 0, 1.40)),
	("ArmL", "Torso", (0.37, 0, 0.93), (0.37, 0, 0.72)),
	("ForearmL", "ArmL", (0.37, 0, 0.72), (0.37, 0, 0.50)),
	("HandL", "ForearmL", (0.37, 0, 0.50), (0.37, 0, 0.40)),
	("ArmR", "Torso", (-0.37, 0, 0.93), (-0.37, 0, 0.72)),
	("ForearmR", "ArmR", (-0.37, 0, 0.72), (-0.37, 0, 0.50)),
	("HandR", "ForearmR", (-0.37, 0, 0.50), (-0.37, 0, 0.40)),
	("ThighL", "Hips", (0.13, 0, 0.50), (0.13, 0, 0.27)),
	("ShinL", "ThighL", (0.13, 0, 0.27), (0.13, 0, 0.0)),
	("ThighR", "Hips", (-0.13, 0, 0.50), (-0.13, 0, 0.27)),
	("ShinR", "ThighR", (-0.13, 0, 0.27), (-0.13, 0, 0.0)),
]
PARENT = {name: parent for name, parent, _h, _t in BONES}
HEAD_AT = {name: Vector(head) for name, _p, head, _t in BONES}
ORDER = [name for name, _p, _h, _t in BONES]

# Limb lengths used to keep the feet on the ground, the height of the foot
# at rest, and per-bone corrections for rigs whose limbs do not hang
# straight down at rest (see rig_generated.py). Identity for this rig.
LEG_LENGTH = {"Thigh": 0.23, "Shin": 0.27}
FOOT_REST = 0.0
CORRECTION = {}

HC = (0, 0, 1.27)  # head centre
HEAD_SIZE = (0.66, 0.6, 0.58)
HEAD_K = 0.74
HEAD_TAPER = -0.04


# --------------------------------------------------------------------------
# The body and the wardrobe
# --------------------------------------------------------------------------
def body_parts():
	"""Comic-book build: big chest, arms, fists and boots; short legs."""
	p = []
	p.append(part(blob((0, 0, 0.53), (0.44, 0.33, 0.22), k=0.6), "TeamDark", "Hips"))
	p.append(part(blob((0, 0, 0.80), (0.60, 0.40, 0.46), k=0.55, taper=0.2, seg=20), "Team", "Torso"))
	p.append(part(blob((0, 0, 0.625), (0.5, 0.37, 0.08), k=0.5), "Leather", "Hips"))
	p.append(part(blob((0, -0.19, 0.625), (0.11, 0.03, 0.1), k=0.4), "Gold", "Hips"))
	# Collar, button strip and chest pockets: small parts catch ink lines.
	p += both(part(blob((0.1, -0.17, 0.985), (0.2, 0.1, 0.08), k=0.5, rot=(0, 22, 0)), "TeamDark", "Torso"))
	p.append(part(blob((0, -0.205, 0.8), (0.06, 0.03, 0.3), k=0.4), "TeamDark", "Torso"))
	for z in (0.9, 0.8, 0.7):
		p.append(part(blob((0, -0.222, z), (0.035, 0.02, 0.035)), "Gold", "Torso"))
	pocket = part(blob((0.17, -0.2, 0.84), (0.15, 0.04, 0.13), k=0.4), "Team", "Torso")
	flap = part(blob((0.17, -0.215, 0.895), (0.16, 0.03, 0.05), k=0.4), "TeamDark", "Torso")
	p += both(pocket) + both(flap)
	# Head: one clean shape; the face itself is a drawing (see face_card).
	p.append(part(blob(HC, HEAD_SIZE, k=HEAD_K, seg=32, rings=18, taper=HEAD_TAPER), "Skin", "Head"))
	p.append(part(blob((0, -0.305, 1.215), (0.12, 0.13, 0.13), k=0.7, taper=-0.3), "Skin", "Head"))
	p += both(part(blob((0.325, 0.02, 1.25), (0.07, 0.13, 0.17), k=0.6), "Skin", "Head"))
	# Arms: heavy forearms and square fists.
	arm = part(blob((0.37, 0, 0.84), (0.2, 0.2, 0.28), k=0.7), "Team", "ArmL")
	fore = part(blob((0.37, 0, 0.62), (0.22, 0.22, 0.27), k=0.65, taper=-0.14), "Team", "ForearmL")
	cuff = part(blob((0.37, 0, 0.52), (0.25, 0.25, 0.07), k=0.5), "TeamDark", "ForearmL")
	hand = part(blob((0.37, 0, 0.44), (0.24, 0.23, 0.2), k=0.6), "Glove", "HandL")
	strap = part(blob((0.3, 0, 0.99), (0.16, 0.2, 0.035), k=0.45), "TeamDark", "Torso")
	for q in (arm, fore, cuff, hand, strap):
		p += both(q)
	# Legs: short, with big boots.
	thigh = part(blob((0.13, 0, 0.39), (0.23, 0.24, 0.27), k=0.65), "TeamDark", "ThighL")
	shin = part(blob((0.13, 0, 0.21), (0.21, 0.22, 0.22), k=0.65), "TeamDark", "ShinL")
	boot = part(blob((0.13, -0.06, 0.075), (0.25, 0.4, 0.15), k=0.5), "Boot", "ShinL")
	top = part(blob((0.13, 0, 0.155), (0.25, 0.26, 0.07), k=0.5), "Boot", "ShinL")
	for q in (thigh, shin, boot, top):
		p += both(q)
	return p


def wardrobe():
	w = {}
	H = "Head"

	def tin_hat(scale=1.0, base=1.445):
		s = scale
		return [
			part(blob((0, 0, base), (0.68 * s, 0.65 * s, 0.42 * s), floor=0.0, seg=24, rings=12), "Hat", H),
			part(tube((0, 0, base - 0.005), 0.51 * s, 0.4 * s, 0.055, seg=24, squash=0.96), "Hat", H),
			part(tube((0, 0, base + 0.035), 0.345 * s, 0.34 * s, 0.03, seg=24, squash=0.96), "TeamDark", H),
		]

	w["Hat_Tin"] = turned(tin_hat(), HC, (-5, 0, 0))
	w["Hat_Tin_Tilt"] = turned(tin_hat(), HC, (-8, 13, 0))
	w["Hat_Tin_Big"] = turned(tin_hat(1.22, 1.40), HC, (7, -5, 0))
	w["Hat_Heavy"] = [
		part(blob((0, 0.01, 1.475), (0.74, 0.72, 0.56), floor=-0.25, seg=24, rings=12, k=0.9), "Hat", H),
		part(tube((0, 0.01, 1.41), 0.385, 0.365, 0.05, seg=24, squash=0.97), "Metal", H),
		part(blob((0, 0.02, 1.75), (0.07, 0.5, 0.07), k=0.7), "Metal", H),
		part(blob((0, 0.3, 1.31), (0.6, 0.2, 0.24), k=0.7), "Hat", H),
	]
	w["Hat_Beret"] = turned([
		part(blob((0.05, 0.02, 1.545), (0.66, 0.64, 0.17), k=0.9), "Accent", H),
		part(tube((0, 0, 1.49), 0.3, 0.3, 0.06, seg=24, squash=0.95), "Black", H),
		part(blob((0.05, 0.02, 1.635), (0.04, 0.04, 0.05)), "Accent", H),
		part(blob((-0.16, -0.24, 1.52), (0.07, 0.03, 0.07)), "Gold", H),
	], HC, (-4, -10, 0))
	w["Hat_Peaked"] = turned([
		part(tube((0, 0, 1.505), 0.305, 0.31, 0.11, seg=24, squash=0.95), "TeamDark", H),
		part(blob((0, 0.01, 1.60), (0.78, 0.76, 0.13), k=0.85, rot=(-9, 0, 0)), "Hat", H),
		part(blob((0, -0.34, 1.455), (0.46, 0.26, 0.035), k=0.8, rot=(12, 0, 0)), "Black", H),
		part(blob((0, -0.305, 1.535), (0.09, 0.04, 0.09), k=0.6), "Gold", H),
	], (0, 0, 1.2), (-7, 0, 0))
	w["Hat_Bandana"] = [
		part(blob((0, 0, 1.36), (0.66, 0.62, 0.42), floor=0.25, seg=24, rings=12, k=0.85), "Accent", H),
		part(blob((0.06, 0.33, 1.42), (0.12, 0.1, 0.1)), "Accent", H),
		part(blob((0.13, 0.38, 1.36), (0.08, 0.06, 0.2), rot=(25, 20, 0)), "Accent", H),
		part(blob((0.0, 0.39, 1.35), (0.08, 0.06, 0.22), rot=(30, -10, 0)), "Accent", H),
	]
	w["Hair_Ponytail"] = [
		part(blob((0, 0.33, 1.40), (0.14, 0.14, 0.14)), "Hair", H),
		part(blob((0, 0.42, 1.27), (0.15, 0.15, 0.34), rot=(25, 0, 0)), "Hair", H),
	]
	w["Hair_Back"] = [part(blob((0, 0.06, 1.3), (0.66, 0.54, 0.5), k=0.8, seg=22), "Hair", H)]
	w["Hair_Sideburns"] = both(part(blob((0.295, -0.08, 1.22), (0.07, 0.1, 0.2), k=0.7), "Hair", H))

	w["Cigar"] = [
		part(tube((0.125, -0.345, 1.11), 0.022, 0.022, 0.17, seg=10, rot=(100, 0, 25)), "Cigar", H),
		part(blob((0.16, -0.42, 1.096), (0.05, 0.05, 0.05)), "Ember", H),
	]
	w["Eyepatch_Strap"] = [
		part(ring((0, 0, 1.36), 0.33, 0.012, seg=28, sides=6, rot=(0, -16, 0), squash=0.93), "Black", H),
	]
	w["Beard"] = [part(blob((0, -0.02, 1.07), (0.6, 0.56, 0.3), k=0.7, floor=-0.2), "Hair", H)]

	T = "Torso"
	w["Pack"] = [
		part(blob((0, 0.25, 0.8), (0.38, 0.2, 0.36), k=0.6), "Leather", T),
		part(tube((0, 0.25, 1.0), 0.07, 0.07, 0.42, rot=(0, 90, 0)), "TeamDark", T),
	]
	w["Pouches"] = both(part(blob((0.15, -0.18, 0.6), (0.11, 0.07, 0.11), k=0.6), "Leather", "Hips"))
	w["Bandolier"] = [part(blob((0, -0.175, 0.8), (0.09, 0.05, 0.6), k=0.6, rot=(0, 38, 0)), "Leather", T)] + [
		part(blob((-0.13 + i * 0.085, -0.2, 0.9 - i * 0.068), (0.035, 0.035, 0.07)), "Gold", T) for i in range(4)]
	w["Vest_Armour"] = [
		part(blob((0, -0.01, 0.8), (0.66, 0.47, 0.4), k=0.5, taper=0.15), "Armour", T),
		part(blob((0, -0.21, 0.82), (0.3, 0.06, 0.2), k=0.5), "Metal", T),
	]
	w["Shoulder_Pads"] = both(part(blob((0.39, 0, 0.955), (0.3, 0.28, 0.18), k=0.6), "Armour", "ArmL"))
	w["Scarf"] = [
		part(blob((0, 0, 1.005), (0.5, 0.44, 0.13), k=0.85), "Accent", T),
		part(blob((0.1, -0.2, 0.9), (0.11, 0.05, 0.24), rot=(0, -12, 0)), "Accent", T),
	]
	w["Medals"] = [part(blob((0.1 + i * 0.065, -0.185, 0.89), (0.05, 0.03, 0.05)), m, T)
		for i, m in enumerate(("Gold", "Accent", "Metal"))] + [
		part(blob((0.165, -0.185, 0.845), (0.19, 0.02, 0.03), k=0.5), "Accent", T)]
	w["Epaulettes"] = both(part(blob((0.36, 0, 1.0), (0.22, 0.2, 0.05), k=0.5), "Gold", "ArmL"))
	w["Belly"] = [part(blob((0, -0.07, 0.72), (0.54, 0.44, 0.38)), "Team", T)]
	return w


def build_face(rig):
	"""A curved card over the front of the head that carries the drawn face.
	It follows the head's own shape, a hair's breadth in front of it."""
	n = 18
	span_t, span_p = 100.0, 100.0
	verts, uvs = [], []
	for j in range(n + 1):
		phi = math.radians(40.0 + span_p * j / n)
		for i in range(n + 1):
			theta = math.radians(-90.0 - span_t / 2 + span_t * i / n)
			x = _spow(math.sin(phi) * math.cos(theta), HEAD_K)
			y = _spow(math.sin(phi) * math.sin(theta), HEAD_K)
			z = _spow(math.cos(phi), HEAD_K)
			s = 1.0 + HEAD_TAPER * z
			lift = 1.014
			verts.append((HC[0] + x * s * HEAD_SIZE[0] / 2 * lift, HC[1] + y * s * HEAD_SIZE[1] / 2 * lift, HC[2] + z * HEAD_SIZE[2] / 2 * lift))
			uvs.append((i / n, 1.0 - j / n))
	faces = []
	for j in range(n):
		for i in range(n):
			a = j * (n + 1) + i
			faces.append((a, a + n + 1, a + n + 2, a + 1))
	mesh = bpy.data.meshes.new("Face")
	mesh.from_pydata(verts, [], faces)
	layer = mesh.uv_layers.new(name="UVMap")
	for loop in mesh.loops:
		layer.data[loop.index].uv = uvs[loop.vertex_index]
	mat = bpy.data.materials.new("Face")
	mesh.materials.append(mat)
	for poly in mesh.polygons:
		poly.use_smooth = True
	mesh.update()
	# The card must face outward.
	if mesh.polygons[0].normal.y > 0:
		mesh.flip_normals()
	obj = bpy.data.objects.new("Face", mesh)
	bpy.context.collection.objects.link(obj)
	obj.vertex_groups.new(name="Head").add(list(range(len(verts))), 1.0, "REPLACE")
	obj.parent = rig
	obj.modifiers.new("Armature", "ARMATURE").object = rig


# --------------------------------------------------------------------------
# Building objects
# --------------------------------------------------------------------------
def build_armature():
	data = bpy.data.armatures.new("Soldier")
	rig = bpy.data.objects.new("Soldier", data)
	bpy.context.collection.objects.link(rig)
	bpy.context.view_layer.objects.active = rig
	bpy.ops.object.mode_set(mode="EDIT")
	made = {}
	for name, parent, head, tail in BONES:
		bone = data.edit_bones.new(name)
		bone.head = head
		bone.tail = tail
		bone.roll = 0.0
		if parent:
			bone.parent = made[parent]
		made[name] = bone
	bpy.ops.object.mode_set(mode="OBJECT")
	return rig


def build_object(name, parts, rig):
	verts, faces, face_mats, groups = [], [], [], {}
	slots = []
	for pv, pf, mat, bone in parts:
		if mat not in slots:
			slots.append(mat)
		offset = len(verts)
		verts += [tuple(v) for v in pv]
		faces += [tuple(i + offset for i in f) for f in pf]
		face_mats += [slots.index(mat)] * len(pf)
		groups.setdefault(bone, []).extend(range(offset, offset + len(pv)))
	mesh = bpy.data.meshes.new(name)
	mesh.from_pydata(verts, [], faces)
	for slot in slots:
		mesh.materials.append(material(slot))
	for poly, index in zip(mesh.polygons, face_mats):
		poly.material_index = index
		poly.use_smooth = True
	mesh.update()
	try:
		mesh.set_sharp_from_angle(angle=math.radians(55))
	except Exception:
		pass
	obj = bpy.data.objects.new(name, mesh)
	bpy.context.collection.objects.link(obj)
	for bone, indices in groups.items():
		obj.vertex_groups.new(name=bone).add(indices, 1.0, "REPLACE")
	obj.parent = rig
	obj.modifiers.new("Armature", "ARMATURE").object = rig
	return obj


# --------------------------------------------------------------------------
# Poses. A pose gives each bone an absolute turn from its rest direction, as
# (x, y, z) degrees: +x leans forward, +z turns to the soldier's left, +y
# rolls toward the soldier's right. Bones left out follow their parent.
# "_hips" moves the hips; without "_lift" the feet are planted on the ground.
# --------------------------------------------------------------------------
def q(x, y, z):
	return Euler((math.radians(x), math.radians(y), math.radians(z)), "XYZ").to_quaternion()


def resolve(pose):
	out = {}
	for name in ORDER:
		if name in pose:
			out[name] = q(*pose[name])
		elif PARENT[name]:
			out[name] = out[PARENT[name]].copy()
		else:
			out[name] = Quaternion()
	offset = Vector(pose.get("_hips", (0, 0, 0)))
	if "_lift" not in pose:
		# Plant the lower foot on the ground.
		lowest = 1e9
		for side in ("L", "R"):
			hip = out["Hips"] @ (HEAD_AT["Thigh" + side] - HEAD_AT["Hips"]) + HEAD_AT["Hips"]
			knee = hip + out["Thigh" + side] @ Vector((0, 0, -LEG_LENGTH["Thigh"]))
			foot = knee + out["Shin" + side] @ Vector((0, 0, -LEG_LENGTH["Shin"]))
			lowest = min(lowest, foot.z)
		offset.z -= lowest - FOOT_REST
	else:
		offset.z += pose["_lift"]
	out["_hips"] = offset
	out["_root"] = Vector(pose.get("_root", (0, 0, 0)))
	return out


def mix(a, b, t):
	"""Blends two resolved poses."""
	out = {}
	for key in a:
		if key.startswith("_"):
			out[key] = a[key].lerp(b[key], t)
		else:
			out[key] = a[key].slerp(b[key], t)
	return out


def ease(t):
	t = max(0.0, min(1.0, t))
	return t * t * (3.0 - 2.0 * t)


def add(pose, **changes):
	out = dict(pose)
	out.update(changes)
	return out


def nudge(pose, bone, dx=0.0, dy=0.0, dz=0.0):
	out = dict(pose)
	x, y, z = out.get(bone, (0, 0, 0))
	out[bone] = (x + dx, y + dy, z + dz)
	return out


STAND = {
	"ArmL": (0, -8, 0), "ArmR": (0, 8, 0), "ForearmL": (-12, -6, 0), "ForearmR": (-12, 6, 0),
}
AIM = {
	"Hips": (0, 0, -18), "Torso": (9, 0, -32), "Head": (2, 0, 0),
	"ArmR": (-12, 32, 0), "ForearmR": (-96, 0, 6), "HandR": (-90, 0, 0),
	"ArmL": (-62, 6, -18), "ForearmL": (-88, 0, -42), "HandL": (-88, 0, -42),
	"ThighL": (-20, -6, -10), "ShinL": (4, -6, -10), "ThighR": (16, 8, -30), "ShinR": (30, 8, -30),
}
DUCK = {
	"Hips": (14, 0, 0), "Torso": (30, 0, 0), "Head": (4, 0, 0),
	"ThighL": (-82, -16, 0), "ShinL": (36, -8, 0), "ThighR": (-82, 16, 0), "ShinR": (36, 8, 0),
	"ArmR": (-8, 24, 0), "ForearmR": (-140, 0, 18), "HandR": (-168, 0, 8),
	"ArmL": (-30, -6, 0), "ForearmL": (-118, 0, -38), "HandL": (-118, 0, -38),
}
COWER = add(DUCK, **{
	"Torso": (44, 0, 0), "Head": (30, 0, 0),
	"ArmR": (-150, 22, 0), "ForearmR": (-205, 0, -30), "HandR": (-200, 0, -30),
	"ArmL": (-150, -22, 0), "ForearmL": (-205, 0, 30), "HandL": (-205, 0, 30),
})
CARRY = {
	"Torso": (16, 0, 0), "Head": (2, 0, 0),
	"ArmR": (0, 24, 0), "ForearmR": (-78, 0, 34), "HandR": (-70, 0, 40),
	"ArmL": (-38, 2, 0), "ForearmL": (-98, 0, -48), "HandL": (-98, 0, -48),
}
SAD = {
	"Torso": (18, 0, 0), "Head": (34, 0, 0),
	"ArmL": (8, -4, 0), "ArmR": (8, 4, 0), "ForearmL": (4, -2, 0), "ForearmR": (4, 2, 0),
}
ON_BACK = {
	"Hips": (-90, 0, 0), "Torso": (-84, 0, 0), "Head": (-70, 0, 0), "_hips": (0, 0.25, 0), "_lift": -0.34,
	"ArmL": (-100, -70, 0), "ArmR": (-100, 70, 0), "ForearmL": (-110, -80, 0), "ForearmR": (-110, 80, 0),
	"ThighL": (-150, -14, 0), "ShinL": (-120, -10, 0), "ThighR": (-140, 18, 0), "ShinR": (-100, 14, 0),
}
ON_FACE = {
	"Hips": (62, 0, 0), "Torso": (96, 0, 0), "Head": (70, 0, 24), "_hips": (0, -0.3, 0), "_lift": -0.14,
	"ArmL": (150, -40, 0), "ArmR": (120, 50, 0), "ForearmL": (160, -50, 0), "ForearmR": (100, 60, 0),
	"ThighL": (-10, -10, 0), "ShinL": (84, -10, 0), "ThighR": (-4, 10, 0), "ShinR": (86, 10, 0),
}


def wave(t, speed=1.0, phase=0.0):
	return math.sin((t * speed + phase) * 2.0 * math.pi)


def clip_duck(t):
	p = nudge(DUCK, "Torso", dx=1.5 * wave(t))
	p = nudge(p, "Head", dx=1.5 * wave(t, 1, 0.2), dz=14 * wave(t, 1, 0.1))
	return resolve(p)


def clip_cower(t):
	p = nudge(COWER, "Head", dz=5 * wave(t, 4), dx=3 * wave(t, 2))
	p = nudge(p, "Torso", dz=3 * wave(t, 4, 0.3), dx=2 * wave(t, 2))
	return resolve(p)


def clip_fidget(t):
	# Reaches up and knocks the hat twice.
	up = add(DUCK, **{"ArmL": (-150, -14, 0), "ForearmL": (-200, 0, 20), "HandL": (-200, 0, 20), "Head": (10, 6, -10)})
	reach = ease(t / 0.25) if t < 0.5 else ease((1.0 - t) / 0.25)
	p = mix(resolve(DUCK), resolve(up), reach)
	tap = resolve(nudge(up, "ForearmL", dx=14))
	knock = max(0.0, wave(t, 4)) if 0.25 < t < 0.75 else 0.0
	return mix(p, tap, knock * reach)


def clip_aim(t):
	p = nudge(AIM, "Torso", dx=1.2 * wave(t))
	p = nudge(p, "ForearmR", dx=0.8 * wave(t))
	return resolve(p)


def clip_shoot(t):
	kick = (1.0 - t) ** 2 * math.sin(min(t * 6.0, 1.0) * math.pi * 0.5)
	p = nudge(AIM, "Torso", dx=-9 * kick)
	p = nudge(p, "Head", dx=-5 * kick)
	p = nudge(p, "ForearmR", dx=-10 * kick)
	p = nudge(p, "HandR", dx=-10 * kick)
	p = nudge(p, "ArmR", dx=8 * kick)
	p = nudge(p, "ForearmL", dx=-8 * kick)
	return resolve(p)


def clip_run(t):
	s = wave(t)
	c = wave(t, 1, 0.25)
	p = dict(CARRY)
	p["ThighL"] = (-48 * s - 8, -4, 0)
	p["ShinL"] = (-48 * s - 8 + 50 * max(0.0, c) + 12, -4, 0)
	p["ThighR"] = (48 * s - 8, 4, 0)
	p["ShinR"] = (48 * s - 8 + 50 * max(0.0, -c) + 12, 4, 0)
	p["Hips"] = (6, 0, 7 * s)
	p = nudge(p, "Torso", dz=-9 * s, dy=3 * s)
	p = nudge(p, "Head", dy=4 * wave(t, 2))
	out = resolve(p)
	out["_hips"].z += 0.035 * abs(wave(t, 1, 0.12))
	return out


def clip_hit(t):
	k = math.sin(min(t * 3.0, 1.0) * math.pi) if t < 0.34 else 0.0
	k = max(k, (1.0 - t) * 0.6 if t >= 0.34 else 0.0)
	p = nudge(DUCK, "Torso", dx=-26 * k, dz=14 * k)
	p = nudge(p, "Head", dx=-22 * k, dz=-12 * k)
	p = nudge(p, "ArmL", dx=-40 * k, dy=-30 * k)
	return resolve(p)


def clip_cheer(t):
	up = (wave(t) + 1.0) * 0.5
	p = {
		"Torso": (-8, 5 * wave(t), 0), "Head": (-14, 8 * wave(t), 0),
		"ArmR": (-165, 12 + 10 * wave(t), 0), "ForearmR": (-185, 0, 0), "HandR": (-185, 0, 0),
		"ArmL": (-165, -12 + 10 * wave(t), 0), "ForearmL": (-190 - 25 * wave(t, 2), 0, 0),
		"ThighL": (-34 * up, -10, 0), "ShinL": (40 * up, -10, 0),
		"ThighR": (-10 * up, 10, 0), "ShinR": (60 * up, 10, 0),
	}
	p["HandL"] = p["ForearmL"]
	out = resolve(p)
	out["_hips"].z += 0.26 * up
	return out


def clip_laugh(t):
	shake = wave(t, 6)
	p = {
		"Hips": (-6, 0, 0), "Torso": (-16 + 3 * shake, 0, 6), "Head": (-30 + 5 * shake, 0, 8),
		"ArmL": (-80, -4, 10), "ForearmL": (-92 + 4 * shake, 0, 6), "HandL": (-92, 0, 6),
		"ArmR": (-4, 22, 0), "ForearmR": (-60, 0, 30), "HandR": (-40, 0, 40),
		"ThighL": (-8, -10, 0), "ShinL": (4, -10, 0), "ThighR": (6, 10, 0), "ShinR": (10, 10, 0),
	}
	out = resolve(p)
	out["_hips"].z += 0.015 * shake
	return out


def clip_salute(t):
	sal = add(STAND, **{
		"Torso": (-4, 0, 0), "Head": (-6, 0, 0),
		"ArmL": (-80, -62, 0), "ForearmL": (-190, -60, 28), "HandL": (-190, -60, 28),
		"ArmR": (0, 14, 0), "ForearmR": (-30, 4, 14), "HandR": (-20, 0, 18),
	})
	rest = add(STAND, **{"ArmR": (0, 14, 0), "ForearmR": (-30, 4, 14), "HandR": (-20, 0, 18)})
	k = ease(t / 0.2) if t < 0.75 else ease((1.0 - t) / 0.25)
	out = mix(resolve(rest), resolve(sal), k)
	out["_hips"].z += 0.05 * max(0.0, math.sin(min(t / 0.2, 1.0) * math.pi))
	return out


def clip_sad(t):
	p = nudge(SAD, "Head", dz=16 * wave(t))
	p = nudge(p, "Torso", dx=2 * wave(t, 2))
	return resolve(p)


def clip_death_back(t):
	stand = resolve(nudge(nudge(AIM, "Torso", dx=-30), "Head", dx=-30))
	air = dict(ON_BACK)
	air.update({"Hips": (-50, 0, 0), "Torso": (-60, 0, 0), "ArmL": (-170, -40, 0), "ArmR": (-170, 40, 0),
		"ForearmL": (-190, -30, 0), "ForearmR": (-190, 30, 0), "ThighL": (-110, -20, 0), "ThighR": (-90, 20, 0),
		"ShinL": (-60, -20, 0), "ShinR": (-40, 20, 0), "_lift": 0.35, "_hips": (0, 0.3, 0)})
	air = resolve(air)
	land = resolve(add(ON_BACK, _hips=(0, 0.75, 0)))
	if t < 0.4:
		out = mix(stand, air, ease(t / 0.4))
	else:
		out = mix(air, land, ease((t - 0.4) / 0.3))
	if t > 0.7:
		# Legs twitch in the air, then drop.
		u = (t - 0.7) / 0.3
		flat = resolve(add(ON_BACK, _hips=(0, 0.75, 0), **{"ThighL": (-96, -14, 0), "ShinL": (-88, -10, 0),
			"ThighR": (-94, 18, 0), "ShinR": (-86, 14, 0), "ArmL": (-90, -80, 0), "ArmR": (-90, 80, 0),
			"ForearmL": (-90, -85, 0), "ForearmR": (-90, 85, 0)}))
		out = mix(land, flat, ease(u * 1.4) * (1.0 - 0.25 * max(0.0, wave(u, 3)) * (1.0 - u)))
	return out


def clip_death_spin(t):
	if t < 0.55:
		u = t / 0.55
		p = add(STAND, **{
			"Hips": (0, 8 * wave(u, 2), 0), "Torso": (-6, 12 * wave(u, 2), 0), "Head": (-10, 16 * wave(u, 2, 0.2), 0),
			"ArmL": (-70, -80, 0), "ForearmL": (-90, -100, 0), "ArmR": (-70, 80, 0), "ForearmR": (-90, 100, 0),
			"ThighL": (-30 * max(0, wave(u, 2)), -8, 0), "ThighR": (-30 * max(0, -wave(u, 2)), 8, 0),
		})
		spin = Quaternion((0, 0, 1), math.radians(540 * ease(u)))
		out = resolve(p)
		for key in list(out):
			if not key.startswith("_"):
				out[key] = spin @ out[key]
		return out
	u = (t - 0.55) / 0.45
	turned_round = Quaternion((0, 0, 1), math.radians(540))
	stand = resolve(add(STAND, **{"ArmL": (-70, -80, 0), "ArmR": (-70, 80, 0)}))
	face = resolve(ON_FACE)
	for pose in (stand, face):
		for key in list(pose):
			if not key.startswith("_"):
				pose[key] = turned_round @ pose[key]
			elif key == "_hips":
				pose[key] = turned_round @ pose[key]
	bounce = 0.06 * max(0.0, math.sin(u * math.pi * 2.0)) * (1.0 - u) if u > 0.5 else 0.0
	out = mix(stand, face, ease(u * 1.6))
	out["_hips"].z += bounce
	return out


CLIPS = [
	# name, seconds, function
	("Duck", 2.4, clip_duck), ("Cower", 0.6, clip_cower), ("Fidget", 1.6, clip_fidget),
	("Aim", 2.0, clip_aim), ("Shoot", 0.22, clip_shoot), ("Run", 0.46, clip_run),
	("Hit", 0.4, clip_hit), ("Cheer", 0.7, clip_cheer), ("Laugh", 1.0, clip_laugh),
	("Salute", 1.4, clip_salute), ("Sad", 2.4, clip_sad),
	("Death_Back", 1.1, clip_death_back), ("Death_Spin", 1.3, clip_death_spin),
]


def animate(rig):
	rig.animation_data_create()
	rest = {b.name: rig.data.bones[b.name].matrix_local.to_3x3().to_quaternion() for b in rig.pose.bones}
	for bone in rig.pose.bones:
		bone.rotation_mode = "QUATERNION"
	for name, seconds, fn in CLIPS:
		action = bpy.data.actions.new(name)
		rig.animation_data.action = action
		frames = max(2, round(seconds * FPS))
		last = {}
		for frame in range(frames + 1):
			pose = fn(frame / frames)
			for bone in rig.pose.bones:
				parent = PARENT[bone.name]
				absolute = pose[bone.name] @ CORRECTION.get(bone.name, Quaternion())
				above = pose[parent] @ CORRECTION.get(parent, Quaternion()) if parent else None
				relative = above.inverted() @ absolute if parent else absolute
				local = rest[bone.name].inverted() @ relative @ rest[bone.name]
				if bone.name in last and last[bone.name].dot(local) < 0.0:
					local.negate()
				last[bone.name] = local.copy()
				bone.rotation_quaternion = local
				bone.keyframe_insert("rotation_quaternion", frame=frame)
				if bone.name in ("Hips", "Root"):
					offset = pose["_hips"] if bone.name == "Hips" else pose["_root"]
					bone.location = rest[bone.name].inverted() @ offset
					bone.keyframe_insert("location", frame=frame)
		track = rig.animation_data.nla_tracks.new()
		track.name = name
		track.strips.new(name, 0, action)
		rig.animation_data.action = None
	for bone in rig.pose.bones:
		bone.rotation_quaternion = Quaternion()
		bone.location = (0, 0, 0)


def main():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.context.scene.render.fps = FPS
	rig = build_armature()
	build_object("Body", body_parts(), rig)
	build_face(rig)
	for name, parts in wardrobe().items():
		build_object(name, parts, rig)
	animate(rig)
	bpy.ops.export_scene.gltf(
		filepath=OUT, export_format="GLB", export_animations=True,
		export_animation_mode="NLA_TRACKS", export_yup=True, export_skins=True,
		export_force_sampling=True, export_apply=False, export_texcoords=True,
	)
	print("wrote", OUT)


if __name__ == "__main__":
	main()
