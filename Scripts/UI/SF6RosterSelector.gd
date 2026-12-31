extends VBoxContainer

signal fighter_selected(roster_idx: int, entry: Dictionary)

var _roster: Array[Dictionary] = []
var _accent: Color = Color("c8ff2e")
var _selected_class_key: int = -99
var _selected_idx: int = 0
var _class_row: HBoxContainer = null
var _variant_row: HBoxContainer = null
var _class_tiles: Dictionary = {}


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 5)


static func is_veteran_entry(entry: Dictionary) -> bool:
	if str(entry.get("kind", "")) != "premade":
		return false
	var path_l: String = (str(entry.get("preset_path", "")) + " " + str(entry.get("path", ""))).to_lower()
	return ("lv6" in path_l) or ("veteran" in path_l)


static func format_entry_short(entry: Dictionary) -> String:
	var nm: String = str(entry.get("name", "Fighter")).to_upper()
	if str(entry.get("kind", "")) == "custom":
		return "%s · CUSTOM" % nm
	return "%s · %s" % [nm, "VETERAN" if is_veteran_entry(entry) else "ROOKIE"]


func setup(roster: Array[Dictionary], accent: Color = Color("c8ff2e"), initial_idx: int = 0) -> void:
	_roster = roster
	_accent = accent
	_ensure_rows()
	_rebuild_class_tiles()
	if not _roster.is_empty():
		select_roster_index(clampi(initial_idx, 0, _roster.size() - 1), false)


func _ensure_rows() -> void:
	if _class_row != null:
		return
	_class_row = HBoxContainer.new()
	_class_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_class_row.add_theme_constant_override("separation", 4)
	add_child(_class_row)

	_variant_row = HBoxContainer.new()
	_variant_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_variant_row.add_theme_constant_override("separation", 6)
	add_child(_variant_row)


func get_selected_index() -> int:
	return _selected_idx


func is_selected_veteran() -> bool:
	if _selected_idx < 0 or _selected_idx >= _roster.size():
		return false
	return is_veteran_entry(_roster[_selected_idx])


func _get_class_key_for_entry(entry: Dictionary) -> int:
	if str(entry.get("kind", "")) == "custom":
		return -1
	return int(entry.get("class_type", 0))


func _get_variants_for_key(ck: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(_roster.size()):
		var e: Dictionary = _roster[i]
		if _get_class_key_for_entry(e) == ck:
			out.append({ "roster_idx": i, "entry": e })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var av: bool = is_veteran_entry(a["entry"] as Dictionary)
		var bv: bool = is_veteran_entry(b["entry"] as Dictionary)
		return (not av) and bv
	)
	return out


func _rebuild_class_tiles() -> void:
	for ch: Node in _class_row.get_children():
		_class_row.remove_child(ch)
		ch.queue_free()
	_class_tiles.clear()

	var keys: Array[int] = []
	for ct: CharacterData.ClassType in ClassFactory.get_playable_classes():
		var k: int = int(ct)
		if not _get_variants_for_key(k).is_empty():
			keys.append(k)
	if not _get_variants_for_key(-1).is_empty():
		keys.append(-1)

	for ck: int in keys:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 58)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var vb: VBoxContainer = VBoxContainer.new()
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER

		var img: TextureRect = TextureRect.new()
		img.custom_minimum_size = Vector2(36, 36)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl_txt: String = "CUSTOM"
		if ck >= 0:
			var ct_enum: CharacterData.ClassType = ck as CharacterData.ClassType
			lbl_txt = ClassFactory.class_enum_to_string(ct_enum).to_upper()
			var cdef: ClassDefinition = ClassFactory.class_registry.get(ct_enum) as ClassDefinition
			if cdef != null and cdef.portrait != null:
				img.texture = cdef.portrait
		vb.add_child(img)

		var lbl: Label = Label.new()
		lbl.text = lbl_txt
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.apply_display_font(lbl, 9)
		lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		vb.add_child(lbl)
		btn.add_child(vb)

		var cap_ck: int = ck
		btn.pressed.connect(func() -> void: _on_class_tile_pressed(cap_ck))
		_class_row.add_child(btn)
		_class_tiles[ck] = btn


func _on_class_tile_pressed(ck: int) -> void:
	var variants: Array[Dictionary] = _get_variants_for_key(ck)
	if variants.is_empty():
		return
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	_selected_class_key = ck
	_selected_idx = int(variants[0]["roster_idx"])
	_refresh_tiles()
	_rebuild_variants(variants)
	fighter_selected.emit(_selected_idx, _roster[_selected_idx])


func select_roster_index(roster_idx: int, emit_sig: bool = false) -> void:
	if _roster.is_empty():
		return
	_selected_idx = clampi(roster_idx, 0, _roster.size() - 1)
	_selected_class_key = _get_class_key_for_entry(_roster[_selected_idx])
	_refresh_tiles()
	_rebuild_variants(_get_variants_for_key(_selected_class_key))
	if emit_sig:
		fighter_selected.emit(_selected_idx, _roster[_selected_idx])


func _refresh_tiles() -> void:
	for ck_var: Variant in _class_tiles.keys():
		var ck: int = int(ck_var)
		var btn: Button = _class_tiles[ck_var] as Button
		if not is_instance_valid(btn):
			continue
		var active: bool = (ck == _selected_class_key)
		var bg: Color = UITheme.get_color("surface_alt") if active else Color(0.08, 0.095, 0.14, 0.72)
		var bd: Color = _accent if active else Color(1.0, 1.0, 1.0, 0.12)
		var st: StyleBoxFlat = UITheme.make_sf6_box(bg, bd, 3 if active else 0, 0, 2, 2)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)


func _rebuild_variants(variants: Array[Dictionary]) -> void:
	for ch: Node in _variant_row.get_children():
		_variant_row.remove_child(ch)
		ch.queue_free()

	for v: Dictionary in variants:
		var r_idx: int = int(v["roster_idx"])
		var e: Dictionary = v["entry"] as Dictionary
		var is_vet: bool = is_veteran_entry(e)
		var btn: Button = Button.new()
		btn.text = format_entry_short(e)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 28)
		btn.clip_text = true
		btn.focus_mode = Control.FOCUS_NONE
		UITheme.apply_sf6_tab(btn, r_idx == _selected_idx, UITheme.FOIL_GOLD if is_vet else _accent, 10, 6, 2)
		var cap_idx: int = r_idx
		btn.pressed.connect(func() -> void:
			if AudioManager != null:
				AudioManager.play_sfx("ui_click")
			_selected_idx = cap_idx
			_rebuild_variants(variants)
			fighter_selected.emit(_selected_idx, _roster[_selected_idx])
		)
		_variant_row.add_child(btn)
