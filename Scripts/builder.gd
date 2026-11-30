class_name Builder extends Node2D

@export var pieces: Array[PieceData]
@export var cross: Node2D
@export var starters: Array[BuildPiece]
@export var picker: GameWindow
@export var preview: Preview
@export var button_prefab: PackedScene
@export var button_grid: Control
@export var painter: Painter
@export var scroller: ScrollContainer

var min_angle := 15

var held: BuildPiece
var held_layer: int
var held_mask: int
var prev_angle := 0.0
var slot := -1
var snap_points: Array[Node2D] = []
var buttons: Array[Button] = []
var built_pieces: Array[BuildPiece] = []
var index := 0

func _ready() -> void:
	for s in starters:
		snap_points.append_array(s.snap_points)
		s.can_break = false
		s.energized = true
	picker.closed.connect(close)
	picker.hide()

	if starters[0] is Station:
		starters[0].title = "Core"
		starters[0].identifier = BuildPiece.Id.Core
		starters[0].description = pieces[BuildPiece.Id.Core].description
		starters[0].setup()

	for i in pieces.size():
		var button = button_prefab.instantiate() as Button
		button.icon = pieces[i].sprite
		button_grid.add_child(button)
		buttons.append(button)
		Main.singleton.register_hoverable(button)
		button.pressed.connect(func(): pick_piece(i))
		button.mouse_entered.connect(func(): show_preview(i))

func load():
	var buildings := Main.singleton.data.buildings
	for i in buildings.size():
		var data = buildings[i]
		var piece = pieces[data[0]].prefab.instantiate() as BuildPiece
		piece.data = pieces[data[0]]
		piece.identifier = data[0] as BuildPiece.Id
		if piece is Station:
			piece.title = pieces[data[0]].title
			piece.description = pieces[data[0]].description
		add_child(piece)
		piece.global_position = Vector2(data[1], data[2])
		piece.rotation = data[3]
		piece.paint_color = data[8]
		piece.energized = data[9] > 0
		Painter.paint_piece(piece, painter.colors[piece.paint_color])
		if piece is Station:
			piece.populate(data[4], data[5])
			piece.update_previews()
			if piece.label: piece.label.text = data[6]
			if piece.functionality:
				if piece.functionality is Pot:
					piece.functionality.phase = max(data[7][0] - 1, 0)
					piece.functionality.prefab_index = data[7][1]
					piece.functionality.change_phase(true)
		built_pieces.append(piece)
		snap_points.append_array(piece.snap_points)

func hide_undiscovered():
	for i in buttons.size():
		buttons[i].visible = Main.singleton.has_seen_materials(pieces[i].recipe)
		buttons[i].get_node("Marker").visible = not Main.singleton.built.has(i)

func focus_next(dir: int):
	if not picker.visible: return
	var visible_buttons := get_visible_buttons()
	focus_button(visible_buttons[index], false)
	index = (index + dir) % visible_buttons.size()
	focus_button(visible_buttons[index], true)

func get_visible_buttons() -> Array[Button]:
	return buttons.filter(func(b): return b.visible)

func focus_button(btn: Button, state: bool):
	btn.toggle_mode = state
	btn.button_pressed = state
	if state:
		scroller.ensure_control_visible(btn)

func open_menu():
	clear()
	picker.show()
	preview.show()
	hide_undiscovered()
	if Main.singleton.input_detection.using_pad: focus_next(0)
	Main.singleton.update_options_opening()

func show_preview(idx: int):
	var data = pieces[idx] as PieceData
	preview.win.show()
	preview.craft_button.hide()
	preview.win.title = data.title.to_upper()
	preview.description.text = Utils.colorize(data.description, "#FFBA49")
	preview.materials.text = Main.singleton.inventory.get_recipe_description(data.recipe)

func pick_piece(idx: int):
	create(idx, true)
	close()

func close():
	if picker.visible:
		picker.hide()
		preview.close()
		Main.singleton.update_options_opening()

func _process(_delta) -> void:
	if Input.is_action_just_pressed("interact"):
		if picker.visible:
			pick_piece(buttons.find(get_visible_buttons()[index]))
			Main.singleton.input_detection.fake_mouse = Main.singleton.bee.body.global_position + Vector2.UP * 600
	if held:
		held.global_position = Main.singleton.input_detection.get_mouse_position(Main.singleton.bee.body)
		held.snap(snap_points)
		cross.visible = not held.can_place()
		if Input.is_action_just_pressed("primary"):
			Main.shake(5, 0.1)
			var can_afford := Main.singleton.inventory.has_materials(held.data.recipe)
			var free := Main.singleton.free_platforms and held is Platform
			if not can_afford and not free:
				Main.pop("INSUFFICIENT MATERIALS!")
				SoundEffects.singleton.add(10, held.global_position)
				return
			held.try_to_place()
			if cross.visible: return
			Main.singleton.mark_built(held.identifier)
			if not free: Main.singleton.inventory.consume_materials(held.data.recipe)
			snap_points.append_array(held.snap_points)
			prev_angle = held.rotation
			built_pieces.append(held)
			if held.body:
				held.body.collision_layer = held_layer
				held.body.collision_mask = held_mask
			create(slot)
		if held.can_rotate:
			if Input.is_action_just_pressed("wheel_up"):
				held.rotation_degrees += min_angle
			if Input.is_action_just_pressed("wheel_down"):
				held.rotation_degrees -= min_angle
		if Input.is_action_just_pressed("cancel"):
			clear()

	# if Input.is_action_just_pressed("slot_1"): create(0, true)
	# if Input.is_action_just_pressed("slot_2"): create(1, true)

func clear():
	if held:
		slot = -1
		prev_angle = held.rotation
		held.queue_free()
		cross.hide()
		held = null
		Main.singleton.update_options_opening()

func create(s: int, discard: bool = false):
	if s == -1: return
	if discard: clear()
	slot = s
	if not pieces[slot]: return
	held = pieces[slot].prefab.instantiate()
	held.data = pieces[slot]
	held.placed = false
	if not held.can_rotate: prev_angle = 0
	if held and held.body:
		held_layer = held.body.collision_layer
		held_mask = held.body.collision_mask
		held.body.collision_layer = 0
		held.body.collision_mask = 0
		held.identifier = slot as BuildPiece.Id
		if held is Station:
			held.title = pieces[slot].title
			held.description = pieces[slot].description
	add_child(held)
	held.rotation = prev_angle
	held.global_position = get_global_mouse_position()
	Main.singleton.update_options_opening()

func remove_piece(target: BuildPiece):
	built_pieces.remove_at(built_pieces.find(target))
	snap_points = snap_points.filter(func(s): return not target.snap_points.has(s))

func recalculate_energy():
	for b in built_pieces:
		# var l = b.body.collision_layer
		# var m = b.body.collision_mask
		# b.body.collision_layer = 0
		# b.body.collision_mask = 0
		b.energized = b.is_any_colliding_with_energized()
		if not b.energized:
			b.modulate = Color.BLUE
		# b.body.collision_layer = l
		# b.body.collision_mask = m
