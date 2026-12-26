"""Run from the variant folder with Blender --background --factory-startup --python."""
from pathlib import Path
import bpy

out = Path(__file__).resolve().parents[1] / ".local"
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
for name, pos, scale, color in [
    ("Base", (0,0,0.06), (0.53,0.53,0.06), (0.03,0.14,0.23,1)),
    ("Block", (0,0,0.45), (0.37,0.37,0.33), (0.06,0.56,0.55,1)),
    ("Stripe", (0,0,0.54), (0.38,0.38,0.06), (0.98,0.53,0.08,1)),
]:
    bpy.ops.mesh.primitive_cube_add(location=pos)
    obj = bpy.context.object
    obj.name, obj.scale = name, scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel = obj.modifiers.new("Edge", "BEVEL")
    bevel.width, bevel.segments = .034, 4
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    obj.data.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=str(out/"probe.blend"))
bpy.ops.export_scene.gltf(filepath=str(out/"probe.glb"),export_format='GLB',export_apply=True)
