"""Prepares an AI-generated character model (TripoSR and similar) for the
game: stands it upright facing forward, puts its feet on the ground, scales
it to soldier height and thins the mesh.

    python3 tools/blender/prepare_generated.py in.glb out.glb [faces]
"""
import sys
import bpy
from mathutils import Matrix, Vector

src, out = sys.argv[1], sys.argv[2]
faces = int(sys.argv[3]) if len(sys.argv) > 3 else 14000
HEIGHT = 1.72

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh = obj.data
# TripoSR's figure comes out with its head toward -Y and its face toward +X.
# Blender wants up = +Z and front = -Y.
turn = Matrix(((0, 0, 1), (-1, 0, 0), (0, -1, 0)))
for v in mesh.vertices:
	v.co = turn @ v.co
zs = [v.co.z for v in mesh.vertices]
xs = [v.co.x for v in mesh.vertices]
ys = [v.co.y for v in mesh.vertices]
scale = HEIGHT / (max(zs) - min(zs))
shift = Vector((-(max(xs) + min(xs)) / 2, -(max(ys) + min(ys)) / 2, -min(zs)))
for v in mesh.vertices:
	v.co = (v.co + shift) * scale
mesh.update()
if len(mesh.polygons) > faces:
	mod = obj.modifiers.new("thin", "DECIMATE")
	mod.ratio = faces / len(mesh.polygons)
	bpy.ops.object.modifier_apply(modifier=mod.name)
for poly in mesh.polygons:
	poly.use_smooth = True
mat = bpy.data.materials.new("Generated")
mat.use_nodes = True
if mesh.color_attributes:
	nodes = mat.node_tree
	colour = nodes.nodes.new("ShaderNodeVertexColor")
	colour.layer_name = mesh.color_attributes[0].name
	nodes.links.new(colour.outputs["Color"], nodes.nodes["Principled BSDF"].inputs["Base Color"])
mesh.materials.clear()
mesh.materials.append(mat)
obj.name = "Figure"
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_vertex_color="MATERIAL")
print("wrote", out, "faces", len(mesh.polygons))
