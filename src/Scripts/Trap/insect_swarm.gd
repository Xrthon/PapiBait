class_name InsectSwarm
extends Node2D

@export var insect_scene : PackedScene
@export var tile_map_layer : TileMapLayer
@export var insect_count : int = 28

@export_group("Mouvement")
@export var max_speed : float = 185.0
@export var steering_force : float = 520.0
@export var neighbor_radius : float = 70.0
@export var separation_radius : float = 26.0
@export var wall_look_ahead : float = 36.0
@export var release_speed : float = 170.0

@export_group("Poids")
@export var separation_weight : float = 1.6
@export var alignment_weight : float = 0.8
@export var cohesion_weight : float = 0.7
@export var chase_weight : float = 1.3
@export var wall_weight : float = 2.5

@export_group("Danger")
@export var kill_radius : float = 14.0

var insects : Array[Node2D] = []
var velocities : PackedVector2Array = PackedVector2Array()
var target : Player
var is_released : bool = false

func _ready() -> void:
	set_physics_process(false)
	if tile_map_layer == null:
		tile_map_layer = _find_tile_map_layer()

func release(origin : Vector2) -> void:
	if is_released or insect_scene == null:
		return
	is_released = true
	target = get_tree().get_first_node_in_group("player") as Player
	for _insect_index in insect_count:
		var insect : Node2D = insect_scene.instantiate()
		add_child(insect)
		insect.global_position = origin + Vector2(randf_range(-12.0, 12.0), randf_range(-12.0, 0.0))
		insects.append(insect)
		velocities.append(Vector2.UP.rotated(randf_range(-1.2, 1.2)) * release_speed * randf_range(0.6, 1.0))
	set_physics_process(true)

func _physics_process(delta : float) -> void:
	var is_chasing : bool = _is_target_alive()
	for insect_index in insects.size():
		var insect : Node2D = insects[insect_index]
		var insect_velocity : Vector2 = velocities[insect_index]
		var steering : Vector2 = _flock_force(insect_index) + _wall_force(insect.global_position, insect_velocity) * wall_weight
		if is_chasing:
			steering += _seek(insect.global_position, insect_velocity, target.global_position) * chase_weight
		insect_velocity = (insect_velocity + steering.limit_length(steering_force) * delta).limit_length(max_speed)
		velocities[insect_index] = insect_velocity
		insect.global_position += insect_velocity * delta
		insect.scale.x = -1.0 if insect_velocity.x < 0.0 else 1.0
		insect.rotation = clampf(insect_velocity.y / max_speed, -0.5, 0.5) * insect.scale.x
		if is_chasing and insect.global_position.distance_to(target.global_position) < kill_radius:
			target.die()
			is_chasing = false

func _flock_force(insect_index : int) -> Vector2:
	var insect_position : Vector2 = insects[insect_index].global_position
	var current_velocity : Vector2 = velocities[insect_index]
	var separation : Vector2 = Vector2.ZERO
	var alignment : Vector2 = Vector2.ZERO
	var center : Vector2 = Vector2.ZERO
	var neighbor_count : int = 0
	
	for other_index in insects.size():
		if other_index == insect_index:
			continue
		var offset : Vector2 = insects[other_index].global_position - insect_position
		var distance : float = offset.length()
		if distance > neighbor_radius or distance == 0.0:
			continue
		neighbor_count += 1
		alignment += velocities[other_index]
		center += insects[other_index].global_position
		if distance < separation_radius:
			separation -= offset / distance * (separation_radius - distance) / separation_radius
	if neighbor_count == 0:
		return Vector2.ZERO
	var alignment_force : Vector2 = (alignment / neighbor_count).normalized() * max_speed - current_velocity
	var cohesion_force : Vector2 = _seek(insect_position, current_velocity, center / neighbor_count)
	var separation_force : Vector2 = Vector2.ZERO
	if separation != Vector2.ZERO:
		separation_force = separation.normalized() * max_speed - current_velocity
	return separation_force * separation_weight + alignment_force * alignment_weight + cohesion_force * cohesion_weight

func _seek(from_position : Vector2, current_velocity : Vector2, target_position : Vector2) -> Vector2:
	return from_position.direction_to(target_position) * max_speed - current_velocity

func _wall_force(insect_position : Vector2, insect_velocity : Vector2) -> Vector2:
	if tile_map_layer == null:
		return Vector2.ZERO
	if _is_solid(insect_position):
		return Vector2.UP * max_speed * 2.0
	var probe : Vector2 = insect_position + insect_velocity.normalized() * wall_look_ahead
	if _is_solid(probe):
		return probe.direction_to(insect_position) * max_speed - insect_velocity
	return Vector2.ZERO

func _is_solid(world_position : Vector2) -> bool:
	var cell : Vector2i = tile_map_layer.local_to_map(tile_map_layer.to_local(world_position))
	return tile_map_layer.get_cell_source_id(cell) != -1

func _is_target_alive() -> bool:
	return target != null and is_instance_valid(target) and not target.health_component.is_dead()

func _find_tile_map_layer() -> TileMapLayer:
	var current_scene : Node = get_tree().current_scene
	if current_scene == null:
		return null
	var found_layers : Array[Node] = current_scene.find_children("*", "TileMapLayer", true, false)
	if found_layers.is_empty():
		return null
	return found_layers[0] as TileMapLayer
