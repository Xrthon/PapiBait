class_name  ChangeLevelDoor
extends Node2D

signal open_door()

@export var starts_open : bool = false

var is_open : bool = false

func _ready() -> void:
	open_door.connect(_open_door_with_button)
	if starts_open:
		is_open = true
		%Door.play("open")
	else:
		%Door.play("close")

func is_completed(body: Node2D) -> bool:
	return is_open and body is Player

func _open_door_with_button() -> void: 
	if is_open:
		return
	is_open = true
	%Door.play("opening")
	for body in %DoorArea.get_overlapping_bodies():
		if is_completed(body):
			GameManager.level_completed.emit()
			return

func _on_area_2d_body_entered(body: Node2D) -> void:
	if is_completed(body) :  
		GameManager.level_completed.emit()
