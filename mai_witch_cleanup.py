import bpy
import bmesh

print("=== WITCH MODEL CLEANUP STARTED ===")

# Settings
MIN_VERTICES = 3000          # Delete any component smaller than this
JOIN_MAIN_PARTS = True       # Join the remaining big pieces into one object
REMOVE_DOUBLES = True
REMOVE_DEGENERATE = True

# Make sure we are in Object mode
bpy.ops.object.mode_set(mode='OBJECT')

# Get all mesh objects
mesh_objects = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']

print(f"Found {len(mesh_objects)} mesh objects")

# Sort by vertex count (biggest first)
mesh_objects.sort(key=lambda o: len(o.data.vertices), reverse=True)

# Keep only the large components
kept = []
deleted = 0

for obj in mesh_objects:
    vert_count = len(obj.data.vertices)
    if vert_count >= MIN_VERTICES:
        kept.append(obj)
        print(f"KEEPING: {obj.name} ({vert_count} verts)")
    else:
        bpy.data.objects.remove(obj, do_unlink=True)
        deleted += 1

print(f"\nDeleted {deleted} small pieces")
print(f"Remaining objects: {len(kept)}")

if not kept:
    print("No objects left! Lower MIN_VERTICES and try again.")
else:
    # Select the remaining objects
    bpy.ops.object.select_all(action='DESELECT')
    for obj in kept:
        obj.select_set(True)
    
    bpy.context.view_layer.objects.active = kept[0]

    if JOIN_MAIN_PARTS and len(kept) > 1:
        print("Joining main parts...")
        bpy.ops.object.join()
        print("Joined into one object:", bpy.context.active_object.name)

    # Basic cleanup
    obj = bpy.context.active_object
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')

    if REMOVE_DOUBLES:
        bpy.ops.mesh.remove_doubles(threshold=0.0001)
        print("Removed doubles")

    if REMOVE_DEGENERATE:
        bpy.ops.mesh.dissolve_degenerate(threshold=0.0001)
        print("Removed degenerate geometry")

    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')

    print("\n=== CLEANUP FINISHED ===")
    print(f"Final object: {obj.name}")
    print(f"Final vertices: {len(obj.data.vertices)}")
    print(f"Final faces: {len(obj.data.polygons)}")
