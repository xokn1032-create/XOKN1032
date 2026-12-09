
import bpy
import bmesh

bpy.ops.wm.open_mainfile(
    filepath="/root/witch.blend"
)

obj = bpy.data.objects["geometry_0"]

bm = bmesh.new()
bm.from_mesh(obj.data)

wire = 0
boundary = 0
manifold = 0
multiple = 0

for edge in bm.edges:

    count = len(edge.link_faces)

    if count == 0:
        wire += 1

    elif count == 1:
        boundary += 1

    elif count == 2:
        manifold += 1

    else:
        multiple += 1

degenerate = sum(
    1 for face in bm.faces
    if face.calc_area() < 1e-12
)

print("\n===== INTEGRITY REPORT =====")
print("Wire edges:", wire)
print("Boundary edges:", boundary)
print("Manifold edges:", manifold)
print("Edges with >2 faces:", multiple)
print("Degenerate faces:", degenerate)

print("Total faces:", len(bm.faces))
print("Total edges:", len(bm.edges))

bm.free()

print("\n===== FINISHED =====")
