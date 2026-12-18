extends RefCounted
class_name CustomFighterCardPool

const CARD_DISPLAY_SCENE: PackedScene = preload("res://Scenes/CardDisplay.tscn")
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")


static func populate_grid(
	card_grid: GridContainer,
	selected_class: CharacterData.ClassType,
	is_sandbox: bool,
	card_filter: int,
	selected_cards: Array[String],
	on_toggle: Callable
) -> void:
	for c: Node in card_grid.get_children():
		c.queue_free()

	var pool: Array[ActionData] = CardCollectionStore.get_owned_actions(
		CustomFighterStoreScript.get_legal_card_pool(selected_class, is_sandbox)
	)
	for action: ActionData in pool:
		if card_filter == 1 and action.type != ActionData.Type.OFFENCE:
			continue
		if card_filter == 2 and action.type != ActionData.Type.DEFENCE:
			continue

		var wrapper: Button = Button.new()
		wrapper.custom_minimum_size = Vector2(148, 205)
		wrapper.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		wrapper.flat = true

		var disp: Control = CARD_DISPLAY_SCENE.instantiate() as Control
		wrapper.add_child(disp)
		disp.call("set_card_data", action)
		disp.scale = Vector2(0.62, 0.62)
		disp.position = Vector2(4, 6)
		disp.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var equipped: bool = action.display_name in selected_cards
		disp.modulate = Color.WHITE if equipped else Color(0.55, 0.55, 0.6, 0.85)
		if equipped:
			var badge: Label = Label.new()
			badge.text = "EQUIPPED"
			badge.position = Vector2(36, 0)
			badge.z_index = 10
			badge.add_theme_font_size_override("font_size", 13)
			badge.add_theme_color_override("font_color", Color.WHITE)
			badge.add_theme_color_override("font_outline_color", Color.BLACK)
			badge.add_theme_constant_override("outline_size", 4)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wrapper.add_child(badge)

		var card_name: String = action.display_name
		wrapper.pressed.connect(func() -> void: on_toggle.call(card_name))
		card_grid.add_child(wrapper)
