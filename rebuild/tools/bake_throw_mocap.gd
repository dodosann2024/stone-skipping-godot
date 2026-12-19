extends SceneTree
## Bake CMU 124_13 retarget clips to res://character/throw_mocap.res


func _init() -> void:
	call_deferred("_go")


func _go() -> void:
	var packed := load("res://assets/boy.glb") as PackedScene
	var model := packed.instantiate()
	root.add_child(model)
	var skel := _find_skel(model)
	var anim := _find_player(model)
	var ThrowClips = load("res://character/throw_clips.gd")
	var lib: AnimationLibrary = ThrowClips.bake_library(anim, skel)
	if lib == null:
		push_error("bake failed")
		quit(1)
		return
	var err := ResourceSaver.save(lib, "res://character/throw_mocap.res")
	print("BAKED_RES err=%d" % err)
	quit(0 if err == OK else 1)


func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var f := _find_skel(c)
		if f:
			return f
	return null


func _find_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_player(c)
		if f:
			return f
	return null
