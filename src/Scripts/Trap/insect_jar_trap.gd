class_name InsectJarTrap
extends Node2D

@export var whole_texture : Texture2D
@export var broken_texture : Texture2D
@export var release_offset : Vector2 = Vector2(0, -48)

@onready var jar_sprite : Sprite2D = %JarSprite
@onready var swarm : InsectSwarm = %InsectSwarm
@onready var break_sound : AudioStreamPlayer2D = %BreakSound

var is_broken : bool = false

func _ready() -> void:
	jar_sprite.texture = whole_texture

func activate() -> void:
	if is_broken:
		return
	is_broken = true
	jar_sprite.texture = broken_texture
	break_sound.play()
	swarm.release(global_position + release_offset)
