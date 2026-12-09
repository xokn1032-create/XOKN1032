
import bpy

bpy.ops.wm.open_mainfile(filepath="/root/witch.blend")

print("\n====== CHARACTER DETAILS ======")

for obj in bpy.context.scene.objects:

    print("\nObject:", obj.name)
    print("Type:", obj.type)
    print("Location:", tuple(obj.location))
    print("Scale:", tuple(obj.scale))

    if obj.type == "MESH":

        print("Dimensions:", tuple(obj.dimensions))

        print("Vertex groups:",
              len(obj.vertex_groups))

        for group in obj.vertex_groups:
            print("Group:", group.name)

        print("Materials:",
              [m.name for m in obj.data.materials])

    if obj.type == "ARMATURE":
        print("Bones:", len(obj.data.bones))

print("\n====== END ======")
