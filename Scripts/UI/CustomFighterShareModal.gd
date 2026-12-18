extends Control
class_name CustomFighterShareModal

const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")

signal fighter_imported(data: Dictionary, swapped_cards: Array[String])

var _overlay: ColorRect = null
var _input: LineEdit = null
var _err_lbl: Label = null


func open_modal() -> void:
	AudioManager.play_sfx("ui_click")
	if _overlay == null:
		_build_modal()
	if _err_lbl != null:
		_err_lbl.text = ""
	if _input != null:
		var clip: String = DisplayServer.clipboard_get().strip_edges() if DisplayServer.get_name() != "headless" else ""
		_input.text = clip if clip.begins_with(CustomFighterStoreScript.SHARE_PREFIX) else ""
		_input.grab_focus()
	_overlay.visible = true


func _build_modal() -> void:
	_overlay = ColorRect.new()
	_overlay.name = "ImportShareCodeOverlay"
	_overlay.color = Color(0.0, 0.0, 0.0, 0.78)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 220)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.10, 0.98)
	style.border_color = Color(0.85, 0.85, 0.85, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "IMPORT FIGHTER SHARE CODE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	vb.add_child(title)

	var hint: Label = Label.new()
	hint.text = "Paste a CLASH1:... code shared by a friend (auto-filled from clipboard if present)."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.72, 0.72, 0.72))
	vb.add_child(hint)

	_input = LineEdit.new()
	_input.placeholder_text = "CLASH1:eyJ2IjoxLC..."
	_input.custom_minimum_size = Vector2(0, 38)
	vb.add_child(_input)

	_err_lbl = Label.new()
	_err_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_err_lbl.add_theme_font_size_override("font_size", 13)
	_err_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	vb.add_child(_err_lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	var cancel_btn: Button = Button.new()
	cancel_btn.text = "CANCEL"
	cancel_btn.custom_minimum_size = Vector2(140, 38)
	cancel_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back")
		_overlay.visible = false
	)
	row.add_child(cancel_btn)

	var confirm_btn: Button = Button.new()
	confirm_btn.text = "IMPORT & SAVE"
	confirm_btn.custom_minimum_size = Vector2(170, 38)
	confirm_btn.pressed.connect(_on_confirm_import_code)
	row.add_child(confirm_btn)


func _on_confirm_import_code() -> void:
	if _input == null:
		return
	var res: Dictionary = CustomFighterStoreScript.decode_share_code(_input.text)
	if not bool(res.get("ok", false)):
		AudioManager.play_sfx("error")
		if _err_lbl != null:
			_err_lbl.text = str(res.get("error", "Invalid share code."))
		return
	var data: Dictionary = res["data"] as Dictionary
	var swapped_cards: Array[String] = []
	var deck_v: Variant = data.get("deck_cards", [])
	if deck_v is Array:
		var clean_deck: Array[String] = []
		for cn_v: Variant in (deck_v as Array):
			var cname: String = str(cn_v)
			if CardCollectionStore.is_card_owned(cname):
				clean_deck.append(cname)
			else:
				var orig_act: ActionData = ClassFactory.find_action_resource(cname)
				var sub_name: String = "Basic Block" if (orig_act != null and orig_act.type == ActionData.Type.DEFENCE) else "Basic Light"
				clean_deck.append(sub_name)
				swapped_cards.append(cname)
		data["deck_cards"] = clean_deck
	var err: Error = CustomFighterStoreScript.save_fighter(data)
	if err != OK:
		AudioManager.play_sfx("error")
		if _err_lbl != null:
			_err_lbl.text = "Failed to save imported fighter."
		return
	AudioManager.play_sfx("ui_confirm")
	_overlay.visible = false
	fighter_imported.emit(data, swapped_cards)
