"""Gives an AI-generated character (TripoSR and similar) a skeleton and the
shared Tin Hats animations, so it can be used as a soldier.

    python3 tools/blender/rig_generated.py in.glb landmarks.json out.glb

in.glb is the raw model from the generator. landmarks.json says how to stand
it up and where its joints are (measured by eye from a front and side view):

    {"turn": [[..],[..],[..]], "yaw": -26.4, "faces": 14000,
     "joints": {"hips": [x,y,z], "chest": .., "neck": .., "crown": ..,
                "shoulder_l": .., "elbow_l": .., "wrist_l": .., "hand_l": ..,
                "shoulder_r": .., ..., "hip_l": .., "knee_l": .., "ankle_l": .., ...}}

Blender axes: Z up, the soldier faces -Y, its left hand is at +X.
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(__file__))
src, landmarks_path, out = sys.argv[1], sys.argv[2], sys.argv[3]
sys.argv = [sys.argv[0], out]
import make_cast as cast  # noqa: E402

HEIGHT = 1.72
spec = json.load(open(landmarks_path))
J = {k: Vector(v) for k, v in spec["joints"].items()}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = cast.FPS
bpy.ops.import_scene.gltf(filepath=src)
obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh = obj.data

# Stand the figure up, face it forward, feet on the ground, soldier height.
turn = Matrix.Rotation(math.radians(spec.get("yaw", 0.0)), 3, "Z") @ Matrix(spec.get("turn", [[1, 0, 0], [0, 1, 0], [0, 0, 1]]))
for v in mesh.vertices:
	v.co = turn @ v.co
P = np.array([v.co[:] for v in mesh.vertices])
scale = HEIGHT / (P[:, 2].max() - P[:, 2].min())
shift = Vector((-(P[:, 0].max() + P[:, 0].min()) / 2, -(P[:, 1].max() + P[:, 1].min()) / 2, -P[:, 2].min()))
for v in mesh.vertices:
	v.co = (v.co + shift) * scale
mesh.update()
faces = spec.get("faces", 14000)
if len(mesh.polygons) > faces:
	mod = obj.modifiers.new("thin", "DECIMATE")
	mod.ratio = faces / len(mesh.polygons)
	bpy.ops.object.modifier_apply(modifier=mod.name)
for poly in mesh.polygons:
	poly.use_smooth = True
mat = bpy.data.materials.new("Generated")
mat.use_nodes = True
if mesh.color_attributes:
	colour = mat.node_tree.nodes.new("ShaderNodeVertexColor")
	colour.layer_name = mesh.color_attributes[0].name
	mat.node_tree.links.new(colour.outputs["Color"], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
mesh.materials.clear()
mesh.materials.append(mat)
obj.name = "Body"

# The skeleton, with the same bone names as the hand-built soldier.
bones = [("Root", None, Vector((0, J["hips"].y, 0)), Vector((0, J["hips"].y, 0.12))),
	("Hips", "Root", J["hips"], J["hips"].lerp(J["chest"], 0.25)),
	("Torso", "Hips", J["hips"].lerp(J["chest"], 0.25), J["chest"]),
	("Head", "Torso", J["neck"], J["crown"])]
for side, s in (("L", "l"), ("R", "r")):
	bones += [("Arm" + side, "Torso", J["shoulder_" + s], J["elbow_" + s]),
		("Forearm" + side, "Arm" + side, J["elbow_" + s], J["wrist_" + s]),
		("Hand" + side, "Forearm" + side, J["wrist_" + s], J["hand_" + s])]
for side, s in (("L", "l"), ("R", "r")):
	bones += [("Thigh" + side, "Hips", J["hip_" + s], J["knee_" + s]),
		("Shin" + side, "Thigh" + side, J["knee_" + s], J["ankle_" + s])]
cast.BONES = [(n, p, tuple(h), tuple(t)) for n, p, h, t in bones]
cast.PARENT = {n: p for n, p, _h, _t in bones}
cast.HEAD_AT = {n: Vector(h) for n, _p, h, _t in bones}
cast.ORDER = [n for n, _p, _h, _t in bones]
# Limbs do not hang straight down at rest, so each gets a correction that
# says how far it is from "straight down"; the animations are written for
# limbs that start straight down.
down = Vector((0, 0, -1))
for n, _p, h, t in bones:
	if n[:-1] in ("Arm", "Forearm", "Hand", "Thigh", "Shin"):
		cast.CORRECTION[n] = (t - h).normalized().rotation_difference(down)
thigh = (J["knee_l"] - J["hip_l"]).length
shin = (J["ankle_l"] - J["knee_l"]).length
cast.LEG_LENGTH = {"Thigh": thigh, "Shin": shin}
cast.FOOT_REST = J["hip_l"].z - thigh - shin

rig = cast.build_armature()
# Skin: each vertex follows the nearest bones, blended where they meet.
segments = [(n, Vector(h), Vector(t)) for n, _p, h, t in bones if n != "Root"]
groups = {n: obj.vertex_groups.new(name=n) for n, _h, _t in segments}


def distance(p, a, b):
	ab = b - a
	u = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
	return (p - (a + ab * u)).length


for v in mesh.vertices:
	scored = sorted(((distance(v.co, a, b), n) for n, a, b in segments))
	# Arms only claim what is beyond the shoulder; the body keeps the rest.
	side = abs(v.co.x)
	keep = []
	for d, n in scored[:4]:
		if n.startswith(("Arm", "Forearm", "Hand")) and side < abs(J["shoulder_l"].x) * 0.82:
			continue
		if n.startswith(("Thigh", "Shin")) and v.co.z > J["hips"].z + 0.06:
			continue
		if n == "Head" and v.co.z < J["neck"].z - 0.05:
			continue
		keep.append((d, n))
	if not keep:
		keep = [(0.0, "Torso")]
	best = keep[0][0]
	weights = [(math.exp(-((d - best) / 0.035) ** 2), n) for d, n in keep[:3]]
	total = sum(w for w, _n in weights)
	for w, n in weights:
		if w / total > 0.02:
			groups[n].add([v.index], w / total, "REPLACE")
obj.parent = rig
obj.modifiers.new("Armature", "ARMATURE").object = rig

cast.animate(rig)
bpy.ops.export_scene.gltf(
	filepath=out, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS",
	export_yup=True, export_skins=True, export_force_sampling=True, export_vertex_color="MATERIAL",
)
print("wrote", out, "faces", len(mesh.polygons))
