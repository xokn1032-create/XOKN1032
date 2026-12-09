
import bpy
import bmesh

bpy.ops.wm.open_mainfile(
    filepath="/root/witch.blend"
)

obj = bpy.data.objects["geometry_0"]
mesh = obj.data

bm = bmesh.new()
bm.from_mesh(mesh)

print("\n===== MIRANDA TOPOLOGY =====")

print("Vertices:", len(bm.verts))
print("Edges:", len(bm.edges))
print("Faces:", len(bm.faces))

print(
    "Boundary edges:",
    sum(1 for e in bm.edges if e.is_boundary)
)

print(
    "Non-manifold edges:",
    sum(1 for e in bm.edges if not e.is_manifold)
)

print(
    "UV layers:",
    len(mesh.uv_layers)
)

print(
    "Vertex color layers:",
    len(mesh.color_attributes)
)

print(
    "Polygons:", len(mesh.polygons)
)

bm.free()

print("\n===== INSPECTION COMPLETE =====")
