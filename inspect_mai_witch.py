
import bpy
import os

# Clear default scene
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

# Import character
bpy.ops.import_scene.gltf(
    filepath=os.path.abspath("mai_witch.glb")
)

print("\n========== WITCH MODEL ==========")

for obj in bpy.context.scene.objects:
    print("Name:", obj.name)
    print("Type:", obj.type)

    if obj.type == "MESH":
        print("Vertices:", len(obj.data.vertices))
        print("Polygons:", len(obj.data.polygons))
        print("Materials:", len(obj.data.materials))

    if obj.type == "ARMATURE":
        print("Bones:", len(obj.data.bones))

print("=================================\n")

# Save Blender project
bpy.ops.wm.save_as_mainfile(
    filepath=os.path.abspath("witch.blend")
)

print("Project saved: witch.blend")
