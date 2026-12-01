extends Node2D


@onready var down_btn : RigidBody2D = $BoutonDown
@onready var up_btn: RigidBody2D= $BoutonUp
@onready var up_collision : CollisionShape2D = $BoutonUp/CollisionShape2D
@onready var up_area_collision : CollisionShape2D = $BoutonUp/btn_up_area/CollisionShape2D
@onready var down_collision : CollisionShape2D = $BoutonDown/CollisionShape2D
@export  var level_door : ChangeLevelDoor=null
var btn_state = true
var is_pressed : bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_set_button_state(true)

func _set_button_state(is_up : bool) -> void:
	btn_state = is_up
	up_btn.visible = is_up
	down_btn.visible = not is_up
	up_collision.set_deferred("disabled", not is_up)
	up_area_collision.set_deferred("disabled", not is_up)
	down_collision.set_deferred("disabled", is_up)


func _on_btn_up_area_area_entered(area: Area2D) -> void:
	var elem_contact = area.get_parent()
	if elem_contact is Player and not is_pressed:
		is_pressed = true
		if level_door:
			level_door.open_door.emit()
		_set_button_state(false)


func _on_btn_down_area_area_entered(area: Area2D) -> void:
	var elem_contact = area.get_parent()
	if elem_contact is Player: 
		_set_button_state(false)
