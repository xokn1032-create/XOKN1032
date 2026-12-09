import bpy
import bmesh
from mathutils import Vector

print("=== DECIMATE + SIMPLE RIG ===")

# ========== SETTINGS ==========
TARGET_FACES = 45000          # Aim for around this many faces
DECIMATE_RATIO = 0.12         # Fallback ratio if needed

# ========== 1. DECIMATE ==========
obj = bpy.context.active_object
if not obj or obj.type != 'MESH':
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            bpy.context.view_layer.objects.active = o
            obj = o
            break

print(f"Working on: {obj.name}")
print(f"Before: {len(obj.data.vertices)} verts | {len(obj.data.polygons)} faces")

# Add Decimate modifier
mod = obj.modifiers.new(name="Decimate", type='DECIMATE')
mod.decimate_type = 'COLLAPSE'
mod.ratio = DECIMATE_RATIO

# Apply it
bpy.ops.object.modifier_apply(modifier="Decimate")

print(f"After Decimate: {len(obj.data.vertices)} verts | {len(obj.data.polygons)} faces")

# ========== 2. SIMPLE ARMATURE ==========
# Create armature
bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
arm = bpy.context.active_object
arm.name = "WitchArmature"

ebones = arm.data.edit_bones

# Clear default bone
ebones.remove(ebones[0])

# Create basic bones
def create_bone(name, head, tail, parent=None):
    bone = ebones.new(name)
    bone.head = head
    bone.tail = tail
    if parent:
        bone.parent = parent
    return bone

root = create_bone("Root", (0, 0, 0), (0, 0, 0.1))
spine = create_bone("Spine", (0, 0, 0.1), (0, 0, 0.9), root)
chest = create_bone("Chest", (0, 0, 0.9), (0, 0, 1.3), spine)
head = create_bone("Head", (0, 0, 1.3), (0, 0, 1.7), chest)

# Arms
shoulder_l = create_bone("Shoulder_L", (0.15, 0, 1.25), (0.4, 0, 1.25), chest)
upperarm_l = create_bone("UpperArm_L", (0.4, 0, 1.25), (0.7, 0, 1.1), shoulder_l)
forearm_l = create_bone("ForeArm_L", (0.7, 0, 1.1), (0.95, 0, 0.95), upperarm_l)

shoulder_r = create_bone("Shoulder_R", (-0.15, 0, 1.25), (-0.4, 0, 1.25), chest)
upperarm_r = create_bone("UpperArm_R", (-0.4, 0, 1.25), (-0.7, 0, 1.1), shoulder_r)
forearm_r = create_bone("ForeArm_R", (-0.7, 0, 1.1), (-0.95, 0, 0.95), upperarm_r)

# Legs
thigh_l = create_bone("Thigh_L", (0.12, 0, 0.9), (0.15, 0, 0.45), root)
shin_l = create_bone("Shin_L", (0.15, 0, 0.45), (0.15, 0, 0.05), thigh_l)

thigh_r = create_bone("Thigh_R", (-0.12, 0, 0.9), (-0.15, 0, 0.45), root)
shin_r = create_bone("Shin_R", (-0.15, 0, 0.45), (-0.15, 0, 0.05), thigh_r)

bpy.ops.object.mode_set(mode='OBJECT')

# ========== 3. PARENT WITH AUTOMATIC WEIGHTS ==========
obj.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm

bpy.ops.object.parent_set(type='ARMATURE_AUTO')

print("\n=== DONE ===")
print(f"Final mesh: {len(obj.data.vertices)} verts | {len(obj.data.polygons)} faces")
print("Armature created and mesh parented with automatic weights.")
print("You can now save the file.")
