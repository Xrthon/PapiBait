class_name Trigger
extends Node2D

signal triggered

@export var one_shot := true
@export var saw : Saw 
@export var rock_trap : RockTrap 
@export var traps : Array[Node] = []

var has_triggered : bool = false

func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	if one_shot and has_triggered:
		return
	has_triggered = true
	triggered.emit()
	if saw: 
		saw.activate()
	if rock_trap: 
		rock_trap.activate()
	for trap in traps:
		if trap and trap.has_method("activate"):
			trap.activate()
