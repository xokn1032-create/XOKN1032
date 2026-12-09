import bpy
import bmesh

print("=== WITCH CLEANUP v2 (Loose Parts) ===")

# Settings
MIN_VERTICES = 2500        # Keep pieces with at least this many vertices
JOIN_AFTER = True          # Join the remaining big pieces back together

# Make sure we have an active mesh
obj = bpy.context.active_object
if not obj or obj.type != 'MESH':
    # Try to find the first mesh
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            bpy.context.view_layer.objects.active = o
            obj = o
            break

if not obj:
    print("No mesh object found!")
else:
    print(f"Working on: {obj.name}")
    print(f"Original vertices: {len(obj.data.vertices)}")

    # Go to edit mode and separate by loose parts
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.separate(type='LOOSE')
    bpy.ops.object.mode_set(mode='OBJECT')

    # Now we have many objects
    mesh_objects = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    print(f"Separated into {len(mesh_objects)} pieces")

    # Keep only large ones
    kept = []
    for o in mesh_objects:
        vcount = len(o.data.vertices)
        if vcount >= MIN_VERTICES:
            kept.append(o)
            print(f"KEEP: {o.name} - {vcount} verts")
        else:
            bpy.data.objects.remove(o, do_unlink=True)

    print(f"\nKept {len(kept)} large pieces")

    if kept:
        # Select and join them
        bpy.ops.object.select_all(action='DESELECT')
        for o in kept:
            o.select_set(True)
        bpy.context.view_layer.objects.active = kept[0]

        if JOIN_AFTER and len(kept) > 1:
            bpy.ops.object.join()
            print("Joined remaining parts")

        final = bpy.context.active_object
        print(f"\n=== FINAL RESULT ===")
        print(f"Object: {final.name}")
        print(f"Vertices: {len(final.data.vertices)}")
        print(f"Faces: {len(final.data.polygons)}")
    else:
        print("Nothing left! Try lowering MIN_VERTICES")
