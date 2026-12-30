class_name DeckStatsBar
extends PanelContainer
## Compact live Deck Archetype Tag, Curve Meter, and tactical warning strip for Builder & Circuit Draft.

var _label: RichTextLabel = null


func _init() -> void:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.06, 0.08, 0.94)
	st.border_color = UITheme.get_color("border_subtle")
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	add_theme_stylebox_override("panel", st)

	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.add_theme_font_size_override("normal_font_size", 12)
	add_child(_label)


static func analyze_deck(cards: Array[ActionData]) -> Dictionary:
	var off_cnt: int = 0
	var def_cnt: int = 0
	var total_cost: int = 0
	var openers: int = 0
	var guard_breaks: int = 0
	var parries: int = 0
	var dodges: int = 0
	var valid_count: int = 0

	for c: ActionData in cards:
		if c == null:
			continue
		valid_count += 1
		total_cost += maxi(0, c.cost)
		if c.type == ActionData.Type.OFFENCE:
			off_cnt += 1
		else:
			def_cnt += 1
		if c.is_opener:
			openers += 1
		if c.guard_break:
			guard_breaks += 1
		if c.is_parry:
			parries += 1
		if c.dodge_value > 0:
			dodges += 1

	var avg_cost: float = float(total_cost) / float(maxi(1, valid_count))
	var tag: String = "BALANCED"
	if valid_count < 4:
		tag = "INCOMPLETE"
	elif off_cnt >= def_cnt + 3 and avg_cost <= 1.6:
		tag = "RUSHDOWN"
	elif def_cnt >= off_cnt + 2:
		tag = "FORTRESS"
	elif parries + guard_breaks >= 3:
		tag = "COUNTER-TECH"
	elif avg_cost >= 2.0:
		tag = "HEAVY BRUISER"

	var warnings: Array[String] = []
	if valid_count > 0:
		if openers == 0:
			warnings.append("No Openers")
		if def_cnt == 0:
			warnings.append("No Defence")
		if off_cnt == 0:
			warnings.append("No Offence")
		if avg_cost >= 2.1:
			warnings.append("High Avg Cost")
		if guard_breaks == 0 and valid_count >= 6:
			warnings.append("No Guard Break")

	return {
		"count": valid_count,
		"offence": off_cnt,
		"defence": def_cnt,
		"avg_cost": avg_cost,
		"openers": openers,
		"guard_breaks": guard_breaks,
		"parries": parries,
		"dodges": dodges,
		"archetype": tag,
		"warnings": warnings,
	}


func update_from_cards(cards: Array[ActionData]) -> void:
	if _label == null:
		return
	var info: Dictionary = analyze_deck(cards)
	var tag: String = str(info["archetype"])
	var tag_col: String = "#7fd8ff"
	if tag == "RUSHDOWN":
		tag_col = "#ff7755"
	elif tag == "FORTRESS":
		tag_col = "#66dd99"
	elif tag == "COUNTER-TECH":
		tag_col = "#ffd966"
	elif tag == "HEAVY BRUISER":
		tag_col = "#ff9944"
	elif tag == "INCOMPLETE":
		tag_col = "#aaaaaa"

	var warns: Array = info["warnings"] as Array
	var warn_str: String = ""
	if not warns.is_empty():
		warn_str = "   [color=#ff6666]⚠ %s[/color]" % ", ".join(warns)

	_label.text = "[color=%s][b]%s[/b][/color]  ·  OFF %d / DEF %d  ·  Avg SP [b]%.1f[/b]  ·  Openers: %d  ·  GB: %d  ·  Parry: %d%s" % [
		tag_col,
		tag,
		int(info["offence"]),
		int(info["defence"]),
		float(info["avg_cost"]),
		int(info["openers"]),
		int(info["guard_breaks"]),
		int(info["parries"]),
		warn_str,
	]
