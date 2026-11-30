class_name Hut extends Node2D

enum DoorType {
	None = -1,
	Music,
	Flip,
	Bird,
	Energy,
	Life
}

@export var door: Door
@export var poster: Sprite2D
@export var pickup: Pickup

var door_type: DoorType

func setup(normal: Vector2, hint: Texture2D, mirrored: int, relic: Item.Id):
	Main.singleton.huts.append(self)
	rotate(normal.angle() + PI * 0.5 + randf_range(-0.1, 0.1))
	if pickup:
		pickup.item_index = Main.singleton.object_index
		Main.singleton.object_index += 1
		pickup.rotate(randf() * TAU)
		pickup.item = Item.new(Main.singleton.item_db.items[relic])
	scale.x *= mirrored
	if poster:
		poster.scale.x *= mirrored
		poster.texture = hint
