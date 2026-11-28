class_name Hat extends Node2D

@export var feelers: Node2D
@export var main_sprite: Sprite2D
@export var feather: Sprite2D
@export var string_sprite: Sprite2D
@export var colors: Array[Color]
@export var feathers: Array[Texture2D]
@export var cape: Sprite2D
@export var bee: Bee

var string_pos: Vector2

func _ready() -> void:
	string_pos = string_sprite.position

func _process(_delta) -> void:
	cape.rotation = bee.spring_core.get_direction().x * 0.05
