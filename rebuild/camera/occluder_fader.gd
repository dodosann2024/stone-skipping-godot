class_name OccluderFader
extends Node
## Five rays. A mesh fades only when two of them hit it. Alpha never drops
## below 35%, and no pixel is discarded.

var camera: Camera3D
var player: PlayerBody
var props: Props
var enabled := true
var _tick := 0
var _points: Array[Vector3] = []
var _counts := {}
var _ray: PhysicsRayQueryParameters3D


func _process(delta: float) -> void:
	if props == null:
		return
	_tick += 1
	if enabled and camera != null and player != null and _tick % 2 == 0:
		for item in props.items:
			if item.keep_solid:
				item.hold_solid(true)
			else:
				item.set_target(1.0)
		_mark()
	for item in props.items:
		item.tick(delta)


func _mark() -> void:
	var space := camera.get_world_3d().direct_space_state
	if space == null:
		return
	var origin := camera.global_position
	var feet := player.global_position
	if _points.is_empty():
		_points.resize(5)
	_points[0] = feet + Vector3(0, 1.25, 0)
	_points[1] = feet + Vector3(0, 0.9, 0)
	_points[2] = feet + Vector3(0, 0.55, 0)
	_points[3] = feet + Vector3(-0.1, 0.05, 0)
	_points[4] = feet + Vector3(0.1, 0.05, 0)
	_counts.clear()
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.collision_mask = Constants.LAYER_BLOCK | Constants.LAYER_PROP
		_ray.collide_with_areas = false
		_ray.collide_with_bodies = true
	_ray.exclude = [player.get_rid()]
	for p in _points:
		_ray.from = origin
		_ray.to = p
		var hit := space.intersect_ray(_ray)
		if not hit.has("collider"):
			continue
		var body := hit.collider as StaticBody3D
		if body == null or not body.has_meta("fadable"):
			continue
		var id := body.get_instance_id()
		_counts[id] = int(_counts.get(id, 0)) + 1
		if int(_counts[id]) >= 2:
			var fad: Fadable = body.get_meta("fadable")
			if fad.keep_solid:
				continue
			fad.set_target(Constants.OCCLUSION_MIN)
