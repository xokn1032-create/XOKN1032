import bpy

# Export FBX (recommended for Godot)
bpy.ops.export_scene.fbx(
    filepath="/root/witch_game_ready.fbx",
    use_selection=False,
    apply_scale_options='FBX_SCALE_ALL',
    armature_nodetype='NULL',
    add_leaf_bones=False,
    bake_anim=False
)

# Also export GLB
bpy.ops.export_scene.gltf(
    filepath="/root/witch_game_ready.glb",
    export_format='GLB',
    use_selection=False
)

print("Exported:")
print(" → /root/witch_game_ready.fbx")
print(" → /root/witch_game_ready.glb")
