class_name Bird extends Node2D

@export var body: RigidBody2D
@export var head: RigidBody2D
@export var beak: RigidBody2D
@export var swipe_right: Area2D
@export var swipe_left: Area2D
@export var main_sprites: Array[Node2D]
@export var stripe: Polygon2D
@export var chest: Node2D
@export var beak_sprite: Node2D
@export var blush: Node2D
@export var themes: Array[BirdTheme]
@export var looker: LookAtMouse

var time := 0.0
var target: Node2D
var max_life := 30
var life := max_life
var leaving := false
var species_index := 0
var guts := [Item.Id.Guts, Item.Id.GutsDark, Item.Id.GutsDark, Item.Id.Guts]

func _ready() -> void:
	target = Main.singleton.bee.body
	swipe_left.body_entered.connect(swipe_to_left)
	swipe_right.body_entered.connect(swipe_to_right)
	looker.target = target
	colorize()
	await get_tree().create_timer(29.5).timeout
	if life == max_life: leave()

func colorize():
	var theme = themes.pick_random()
	species_index = themes.find(theme)
	for s in main_sprites: s.self_modulate = theme.main
	stripe.self_modulate = theme.stripe
	chest.self_modulate = theme.chest
	beak_sprite.self_modulate = theme.beak
	blush.modulate = theme.cheeks

func _process(delta: float) -> void:
	var dead = not target or not Main.singleton.bee.health.is_alive()
	time += delta * 5.0
	body.apply_force(Vector2.UP * 2000000 * delta * (sin(time) + 1) * (2 if dead else 1))
	if target and not dead:
		var dir = (target.global_position - beak.global_position).normalized()
		beak.apply_force(dir * 20000 * (sin(time) + 1))
	else:
		leave()

func leave():
	if leaving: return
	leaving = true
	target = null
	await get_tree().create_timer(1).timeout
	Music.bird_attack(false)
	await get_tree().create_timer(9).timeout
	Main.singleton.remove_bird(self)
	queue_free()

func swipe_to_left(_body: Node2D):
	swipe(1)

func swipe_to_right(_body: Node2D):
	swipe(-1)

func swipe(dir: float):
	beak.apply_torque_impulse(dir * 10000000)

func hurt(amount: int, pos: Vector2):
	life -= amount
	var dir := pos - body.global_position
	Effects.singleton.add_many([7, 8], pos + dir.normalized() * 50)
	SoundEffects.singleton.add(40, body.global_position, 1.5)
	Main.shake(20, 0.2)
	if life <= 0:
		Effects.singleton.add_many([1, 7, 8, 12], body.global_position)
		SoundEffects.singleton.add_many([38, 39], body.global_position, 2)
		Main.shake(100, 0.3)
		Main.singleton.remove_bird(self)
		Music.bird_attack(false)
		for i in 3:
			var p = Main.spawn_item(Item.Id.FeatherRobin + species_index, body.global_position)
			p.rotate(randf() * TAU)
			p.call_deferred("launch")
		var eye = Main.spawn_item(Item.Id.EyeRobin + species_index, body.global_position)
		eye.rotate(randf() * TAU)
		eye.call_deferred("launch", 2.5)
		var gut = Main.spawn_item(guts[species_index], body.global_position)
		gut.rotate(randf() * TAU)
		gut.call_deferred("launch", 2.5)
		queue_free()
