
import bpy
import bmesh

bpy.ops.wm.open_mainfile(
    filepath="/root/witch.blend"
)

obj = bpy.data.objects["geometry_0"]

bm = bmesh.new()
bm.from_mesh(obj.data)
bm.verts.ensure_lookup_table()
bm.verts.index_update()

visited = set()
components = []

for start in bm.verts:

    if start.index in visited:
        continue

    stack = [start]
    visited.add(start.index)
    vertices = []

    while stack:
        v = stack.pop()
        vertices.append(v)

        for edge in v.link_edges:
            other = edge.other_vert(v)

            if other.index not in visited:
                visited.add(other.index)
                stack.append(other)

    faces = set()

    for v in vertices:
        faces.update(v.link_faces)

    coords = [
        obj.matrix_world @ v.co
        for v in vertices
    ]

    minimum = [
        min(c[i] for c in coords)
        for i in range(3)
    ]

    maximum = [
        max(c[i] for c in coords)
        for i in range(3)
    ]

    center = [
        sum(c[i] for c in coords) / len(coords)
        for i in range(3)
    ]

    components.append({
        "vertices": len(vertices),
        "faces": len(faces),
        "min": minimum,
        "max": maximum,
        "center": center
    })

components.sort(
    key=lambda x: x["vertices"],
    reverse=True
)

print("\n===== 3D ISLAND MAP =====")

for i, c in enumerate(components[:30]):

    print(f"\nComponent {i+1}")
    print("Vertices:", c["vertices"])
    print("Faces:", c["faces"])
    print("Center:", c["center"])
    print("Minimum:", c["min"])
    print("Maximum:", c["max"])

print("\nTotal components:", len(components))

bm.free()
