
import bpy
import bmesh
from collections import Counter

bpy.ops.wm.open_mainfile(
    filepath="/root/witch.blend"
)

obj = bpy.data.objects["geometry_0"]
bm = bmesh.new()
bm.from_mesh(obj.data)

bm.verts.ensure_lookup_table()

visited = set()
components = []

for start in bm.verts:

    if start.index in visited:
        continue

    stack = [start]
    visited.add(start.index)
    count = 0

    while stack:
        vertex = stack.pop()
        count += 1

        for edge in vertex.link_edges:
            other = edge.other_vert(vertex)

            if other.index not in visited:
                visited.add(other.index)
                stack.append(other)

    components.append(count)

components.sort(reverse=True)

print("\n===== MIRANDA COMPONENTS =====")
print("Connected components:", len(components))
print("Largest components:")

for i, count in enumerate(components[:20]):
    print(f"Component {i+1}: {count} vertices")

print("==============================")

bm.free()
