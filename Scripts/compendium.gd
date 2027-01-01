extends Control

@onready var keyword_container: VBoxContainer = $TabContainer/Traits/MarginContainer/VBoxContainer
@onready var combat_container: VBoxContainer = $TabContainer/Combat/MarginContainer/VBoxContainer
@onready var card_grid: GridContainer = $"TabContainer/Card Library/MarginContainer/GridContainer"
@onready var rules_container: VBoxContainer = $TabContainer/Rules/MarginContainer/VBoxContainer
@onready var modes_container: VBoxContainer = $TabContainer/Modes/MarginContainer/VBoxContainer
@onready var tab_container: TabContainer = $TabContainer
@onready var back_button: Button = $BackButton

# Controls which tab opens first
var initial_tab_index: int = 0

const RULES_DEFS: Dictionary = {
	"Actions": "An action is a move, technique or attack that is used in combat. Every action has a number of traits that convey how the action works.",
	"Passive Abilities": "Passive enhancements that affect all actions. Everyone gets a passive ability from their chosen class.",
	"Combo": "A combo is one or more Offence actions used in a row, without having to check the momentum advantage. If the player on offence runs out of stamina, their combo is over, and they must check the momentum advantage.",
	"Traits": "All actions have one or more traits. A trait is a keyword that conveys information about how an action interacts with other rules elements or traits. Traits can stack unless otherwise noted. Actions are sometimes named for their traits, e.g. an action with the Offence trait is called an Offence action.",
	"Stamina": "Every combatant has a number of stamina points (SP), which is used to keep track of their current stamina as it increases and falls throughout a combat. Stamina can be increased and reduced by you or your opponent’s actions and special abilities.",
	"Health": "Every combatant has a number of hit points (HP) that they must keep track of. Actions can deal damage to you to reduce your HP, or heal yourself to increase your HP (up to your max HP).",
	"Momentum": "Momentum keeps track of who has taken the advantage in combat. Each combatant is allocated either high or low numbers to be theirs. Any time a player is in their ‘half’ of the tracker, they have the momentum advantage, and can use offence actions in combat (once their opponent's combo has ended). Example: With a momentum of 8, player 1 is given low numbers, so 1-4, and player 2 is given high numbers, so 5-8. Whenever player 1 would gain momentum, through actions or special abilities, they would decrease the number. Conversely, whenever player 2 would gain momentum, they would increase the number. For example, if momentum is on 2, player 1 has the momentum advantage, and if the momentum was 1, player 2 would first take SP damage if they use fall back actions, or HP if they are out of SP.",
	"Order of Actions": "When you apply the traits from an action, use the following rules:\n• Apply self-effects from your action (Recover, Heal, Charge, Smoke) before applying your opponent’s effects to yourself.\n• Momentum gains and Fall Back from both actions are combined simultaneously into a single shift (Wall Crush triggers if you start the clash at your wall and use Fall Back).",
	"Wall Crush & Supers": "Pushing your opponent past the end of their side of the Momentum tracker triggers a Wall Crush, draining their SP (or dealing HP damage if they are out of SP) plus any bonus Wall Crush damage. Reaching the far end of your side of the Momentum tracker (slot 1 for P1, slot 8 for P2) also unlocks your Super action for the rest of combat (usable once per match).",
	"Barrier & Thorns": "Starting Barrier grants bonus starting HP (above your max HP) for that fight. Thorns deals damage back to the attacker whenever an attack deals unblocked (>0) damage to you.",
	"Ki (Charge & Discharge)": "Anime Expansion mechanic. Charge actions grant Ki (max 3), which persists between clashes until spent. Discharge actions spend all current Ki to boost their listed stat (+1 per Ki spent) and remain playable at 0 Ki at base stats.",
	"Shadow Clones (Smoke & Ambush)": "Anime Expansion mechanic. Smoke creates a Shadow Clone (max 1). Your Clone absorbs 1 incoming damage, then vanishes. While you have an active Clone, Ambush actions gain Guard Break.",
	"Traps & Mind Game": "Anime Expansion mechanic. Trap actions place a 1-clash Trap on your opponent (max 1 active at a time). If their next action matches the Trap's condition, they take 1 unblockable damage.",
	"Battle Controls & Glossary": "• Right-Click any card to open/close the pinned Glossary Drawer\n• [1–9] Play action card   ·   [Tab] / [Q] / [E] Switch Offence / Defence\n• [R] Toggle Heavy Rage   ·   [T] Cycle Technical Stance\n• [I] Inspect Opponent   ·   [L] Toggle Combat Log   ·   [Esc] Pause / Close"
}

const COMBAT_DEFS: Dictionary = {
	"Combat Rules": "A combat is a 1v1 fight between two 'combatants'. These could be between player characters, non-player characters, or any combination of the two.",
	"Structure": "A ‘Combat’ is played out in a series of ‘Clashes’.",
	"Clash": "Two combatants choose an action secretly, and resolve the results.",
	"Combat": "Combatants resolve clashes until one of them is defeated by losing all their health.",
	"Step 1: Set Stamina and Health": "At the start of every combat, each combatant normally has their maximum stamina and health, however this could be reduced by things like previous fights or environmental effects.",
	"Step 2: Choose Momentum": "The momentum tracker length is determined by the stage, with player 1 taking low numbers, and player 2 taking high numbers. A priority token is also awarded to the player whose class has the highest speed. If the speed is the same, it is awarded randomly.",
	"Step 3: Initial Clash": "The combatants then start with an initial clash, where both combatants secretly choose an action. As no one has a momentum advantage yet, both combatants can choose Offence (with the Opener trait) or Defence actions. The combatants then reveal their actions, and the momentum advantage is awarded as follows:\n• If one combatant chooses an action with the Offence trait, and one combatant chooses an action with the Defence trait, the combatant that chose the Offence action is awarded the momentum advantage.\n• If the traits are the same, the action with lower stamina interrupts the other, taking the momentum advantage.\n• If the stamina is also the same, the player with the priority token goes first, and the priority token switches to the other player.\nWhichever combatant is awarded the momentum advantage has the momentum tracker set to the number on their half closest to the center (e.g. on a tracker of 8, 4 for Low, 5 for High). The combatant with the momentum advantage is now on the attack, and can only use actions with the Offence trait, while the other combatant can only use actions with the Defence trait.",
	"Step 4: Resolve Initial Actions": "The combatants now resolve the effects of their actions, such as using stamina, but ignore any momentum gain or loss from their actions.",
	"Step 5: Clashes": "Now that the initial clash is resolved, combat can continue as normal. The combatant that is on the attack can continue their combo. When a combo is over, the momentum is checked. Whichever combatant has the momentum advantage is now on the offence, and the other combatant is now on the defence. Each clash, combatants secretly choose a move, and this repeats until a combatant loses all their health."
}

const MODES_DEFS: Dictionary = {
	"The Circuit": "A roguelike tournament ladder with a 10-card active hand limit. Draft new actions, stat boosts, and equipment after each win as you climb through 10 nodes per League. Lose a match and the run ends — conquer the Finals to earn Circuit Tokens and advance to the next League or retire as Champion.\n• [b]Bosses & Boss Traits:[/b] Every League features a Mid-Bracket Mini-Boss (Node 5) and a Finals Champion (Node 10) with procedural Boss Traits — such as Juggernaut, Iron Wall, Blitz Champion, Grandmaster, Berserker, or Tactician.\n• [b]Sponsors & Rival Matches:[/b] Sign a Corporate Sponsor (each streamlined to 1–2 focused perks/tradeoffs) to customize your run — watch out for Rival Grudge Matches on the bracket.\n• [b]Training Gyms & Event Rooms:[/b] Branch off the main combat path on the Circuit Map to heal, train, or trigger risk-reward encounters.",
	"Versus (Local, CPU & Online)": "Jump straight into a 1v1 clash! Choose a class portrait and switch between Rookie, Veteran, and Custom fighter variants. Play P1 vs CPU (with AI difficulty & personality), Local 2P, CPU vs CPU (Spectate), or Online 1v1 (Private or Public rooms, optional 20s Turn Timer & Best-of-3). Toggle Arena Hazards for extra stage spice.",
	"Dojo Trials": "36 curated interaction drills, class passive showcases, hybrid-card scenarios, and multi-turn tactical puzzles — including a dedicated Expansion Mechanics section for Ki, Shadow Clones, and Traps. Earn first-clear Circuit Tokens for each trial solved.",
	"Training Lab": "Free-form practice sandbox against a customizable Dummy with Auto-Refill HP/SP, Momentum Pinning, Dummy Behavior presets, and a live Clash Math Inspector.",
	"Daily Challenge": "A deterministic 5-bout ladder seeded by today's calendar date with a rotating global combat mutator. Clear all 5 bouts for +25 bonus Circuit Tokens and extend your Daily Streak.",
	"Iron Gauntlet": "Endless survival mode! Start with a 10-card hand and climb an escalating ladder with Boss Modifiers every 3rd bout (and double Boss Modifiers from Bout 9+). Heal, upgrade stats, or draft/swap cards at the pitstop between bouts.",
	"Boss Rush": "Face all 14 Circuit Bosses back-to-back with any Rookie, Veteran, or Custom fighter! Recover +2 HP and draft a Gear or Heal upgrade after every boss.",
	"Tournament Cup": "Build an 8-fighter single-elimination bracket from Rookie, Veteran, and Custom fighters! Play your own bouts, Spectate CPU vs CPU live, or Fast-Sim to crown a Cup Champion.",
	"Sealed Draft": "Draft an 8-card fighter from scratch (1 of 3 random actions × 8 rounds, plus 1 Equipment) and battle in a 5-bout 1P gauntlet or 2P alternating couch draft duel!",
	"Card Packs & Crafting": "Spend Circuit Tokens on Booster Packs, craft missing cards with Dust (4:1), and chase 3% Foil variants. Includes the Anime Expansion toggle in Settings.",
	"Fight Tape Replays": "Your last 5 completed fights are automatically recorded clash-by-clash. Open Fight Tape from the Game Over screen or Profile to scrub momentum/HP timelines and inspect the Turning Point clash."
}

const CLASS_PASSIVES: Array[Dictionary] = [
	{
		"type": CharacterData.ClassType.HEAVY,
		"name": "HEAVY",
		"stats": "HP 6  ·  SP 4  ·  SPD 1",
		"passive": "Rage",
		"accent": Color("ff4d2e"),
		"dlc": false,
		"desc": "Toggle [R] Rage to pay SP costs with HP (as long as you survive), and automatically pay SP shortfalls with HP when out of SP. Incoming Tiring drains HP if you have 0 SP."
	},
	{
		"type": CharacterData.ClassType.PATIENT,
		"name": "PATIENT",
		"stats": "HP 5  ·  SP 4  ·  SPD 2",
		"passive": "Bide",
		"accent": Color("47b8ff"),
		"dlc": false,
		"desc": "Taking no damage on a Defence action arms Bide, granting +1 Damage on your next damaging Offence action (does not stack)."
	},
	{
		"type": CharacterData.ClassType.QUICK,
		"name": "QUICK",
		"stats": "HP 5  ·  SP 4  ·  SPD 4",
		"passive": "Relentless",
		"accent": Color("33f0a0"),
		"dlc": false,
		"desc": "Every 3rd consecutive Offence action in a combo refunds +1 SP."
	},
	{
		"type": CharacterData.ClassType.TECHNICAL,
		"name": "TECHNICAL",
		"stats": "HP 5  ·  SP 4  ·  SPD 3",
		"passive": "Custom Technique",
		"accent": Color("a6b8ff"),
		"dlc": false,
		"desc": "Use [T] Tech to pay +1 SP and add +Opener (Offence actions only), +Tiring 1, or +Momentum 1 to an action."
	},
	{
		"type": CharacterData.ClassType.ASCENDANT,
		"name": "ASCENDANT",
		"stats": "HP 5  ·  SP 3  ·  SPD 3",
		"passive": "Ascended Form (Anime Expansion)",
		"accent": Color("ffd036"),
		"dlc": true,
		"desc": "At 3 Ki (max), all actions cost -1 SP (min 0) and gain +1 Momentum."
	},
	{
		"type": CharacterData.ClassType.SHINOBI,
		"name": "SHINOBI",
		"stats": "HP 5  ·  SP 4  ·  SPD 4",
		"passive": "Shadow Clone (Anime Expansion)",
		"accent": Color("b26bff"),
		"dlc": true,
		"desc": "A clean Dodge creates a Shadow Clone."
	},
	{
		"type": CharacterData.ClassType.DUELIST,
		"name": "DUELIST",
		"stats": "HP 5  ·  SP 4  ·  SPD 3",
		"passive": "Mind Game (Anime Expansion)",
		"accent": Color("c8ff2e"),
		"dlc": true,
		"desc": "When an opponent avoids triggering your active Trap, gain +1 SP."
	},
]

# We need the CardDisplay scene to spawn cards
const CARD_SCENE: PackedScene = preload("res://Scenes/CardDisplay.tscn")

var is_overlay: bool = false # Default is False (Main Menu Mode)
var _all_library_cards: Array[ActionData] = []
var _lib_search_text: String = ""
var _lib_filter_mode: int = 0 # 0=All, 1=Offence, 2=Defence, 3=Super, 4=Basic
var _lib_count_lbl: Label = null
var _lib_filter_btns: Dictionary = {}

func _ready() -> void:
	clip_contents = true
	back_button.pressed.connect(_on_back_pressed)

	# Consolidated calls
	_build_classes_tab()
	_populate_section(keyword_container, GameManager.KEYWORD_DEFS)
	_populate_section(rules_container, RULES_DEFS)
	_populate_section(combat_container, COMBAT_DEFS)
	_populate_section(modes_container, MODES_DEFS)

	_build_library_filter_bar()
	_populate_card_library()

	if is_overlay:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back_button.text = "Close Help"
		$Background.visible = true
		$Background.mouse_filter = Control.MOUSE_FILTER_STOP
	else:
		back_button.visible = false
	_apply_modern_panel_chrome()
	tab_container.current_tab = initial_tab_index


func _apply_modern_panel_chrome() -> void:
	var bg_rect: ColorRect = get_node_or_null("Background") as ColorRect
	if bg_rect != null:
		bg_rect.color = Color(0.04, 0.04, 0.04, 0.94)

	if tab_container != null:
		tab_container.anchor_left = 0.0
		tab_container.anchor_top = 0.0
		tab_container.anchor_right = 1.0
		tab_container.anchor_bottom = 1.0
		tab_container.offset_left = 24.0
		tab_container.offset_right = -24.0
		tab_container.offset_top = 60.0 if is_overlay else 12.0
		tab_container.offset_bottom = -16.0 if is_overlay else -12.0

		var panel_st: StyleBoxFlat = StyleBoxFlat.new()
		panel_st.bg_color = UITheme.get_color("surface")
		panel_st.border_color = UITheme.get_color("border_subtle")
		panel_st.set_border_width_all(2)
		panel_st.set_corner_radius_all(4)
		panel_st.content_margin_left = 8
		panel_st.content_margin_right = 8
		panel_st.content_margin_top = 8
		panel_st.content_margin_bottom = 8
		tab_container.add_theme_stylebox_override("panel", panel_st)

		var tab_sel: StyleBoxFlat = StyleBoxFlat.new()
		tab_sel.bg_color = Color(0.15, 0.15, 0.15, 1.0)
		tab_sel.border_color = Color(0.85, 0.85, 0.85, 1.0)
		tab_sel.border_width_top = 2
		tab_sel.border_width_left = 1
		tab_sel.border_width_right = 1
		tab_sel.corner_radius_top_left = 4
		tab_sel.corner_radius_top_right = 4
		tab_sel.content_margin_left = 14
		tab_sel.content_margin_right = 14
		tab_sel.content_margin_top = 8
		tab_sel.content_margin_bottom = 8
		tab_container.add_theme_stylebox_override("tab_selected", tab_sel)

		var tab_unsel: StyleBoxFlat = StyleBoxFlat.new()
		tab_unsel.bg_color = Color(0.08, 0.08, 0.08, 0.92)
		tab_unsel.border_color = Color(0.24, 0.24, 0.24, 1.0)
		tab_unsel.border_width_top = 1
		tab_unsel.border_width_left = 1
		tab_unsel.border_width_right = 1
		tab_unsel.corner_radius_top_left = 4
		tab_unsel.corner_radius_top_right = 4
		tab_unsel.content_margin_left = 14
		tab_unsel.content_margin_right = 14
		tab_unsel.content_margin_top = 8
		tab_unsel.content_margin_bottom = 8
		tab_container.add_theme_stylebox_override("tab_unselected", tab_unsel)

		var tab_hov: StyleBoxFlat = tab_unsel.duplicate() as StyleBoxFlat
		tab_hov.bg_color = Color(0.12, 0.12, 0.12, 0.96)
		tab_hov.border_color = Color(0.55, 0.55, 0.55, 1.0)
		tab_container.add_theme_stylebox_override("tab_hovered", tab_hov)

		tab_container.add_theme_color_override("font_selected_color", Color.WHITE)
		tab_container.add_theme_color_override("font_unselected_color", Color(0.68, 0.68, 0.68))
		tab_container.add_theme_color_override("font_hovered_color", Color(0.92, 0.92, 0.92))

	if is_overlay and back_button != null:
		back_button.anchor_left = 1.0
		back_button.anchor_right = 1.0
		back_button.anchor_top = 0.0
		back_button.anchor_bottom = 0.0
		back_button.offset_left = -160.0
		back_button.offset_right = -36.0
		back_button.offset_top = 18.0
		back_button.offset_bottom = 54.0


func _build_library_filter_bar() -> void:
	var card_tab: Node = tab_container.get_node_or_null("Card Library")
	if card_tab == null:
		return
	var margin_parent: Node = card_grid.get_parent()
	if margin_parent == null:
		return
	var wrapper: VBoxContainer = VBoxContainer.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrapper.add_theme_constant_override("separation", 10)

	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	wrapper.add_child(bar)

	var search: LineEdit = LineEdit.new()
	search.placeholder_text = "Search actions or traits (e.g. Parry, Opener, Guard Break)..."
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(txt: String) -> void:
		_lib_search_text = txt.strip_edges().to_lower()
		_render_filtered_library()
	)
	bar.add_child(search)

	_lib_filter_btns.clear()
	for pair: Array in [["ALL", 0], ["OFFENCE", 1], ["DEFENCE", 2], ["SUPER", 3], ["BASIC", 4]]:
		var fbtn: Button = Button.new()
		fbtn.text = str(pair[0])
		fbtn.custom_minimum_size = Vector2(78, 32)
		var fval: int = int(pair[1])
		fbtn.pressed.connect(func() -> void:
			_lib_filter_mode = fval
			_render_filtered_library()
		)
		bar.add_child(fbtn)
		_lib_filter_btns[fval] = fbtn

	_lib_count_lbl = Label.new()
	_lib_count_lbl.add_theme_font_size_override("font_size", 13)
	_lib_count_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	bar.add_child(_lib_count_lbl)

	var milestone_strip: Label = Label.new()
	var cstore: Dictionary = CardCollectionStore.load_store()
	var all_cnt: int = maxi(1, CardCollectionStore.get_all_actions().size())
	var owned_cnt: int = (cstore.get("owned_cards", []) as Array).size()
	var foil_cnt: int = (cstore.get("foil_cards", []) as Array).size()
	var claimed_m: Array = cstore.get("claimed_milestones", []) as Array
	var next_m: String = "All Set & Foil Milestones Unlocked!"
	for m: Dictionary in CardCollectionStore.MILESTONES:
		if not claimed_m.has(str(m.get("id", ""))):
			next_m = "Next: %s (+%d Pack%s)" % [str(m.get("label", "")), int(m.get("packs", 1)), "s" if int(m.get("packs", 1)) != 1 else ""]
			break
	milestone_strip.text = "Set: %d/%d (%d%%)  ·  ✦ Foils: %d  ·  %s" % [
		owned_cnt, all_cnt, roundi(100.0 * float(owned_cnt) / float(all_cnt)), foil_cnt, next_m
	]
	milestone_strip.add_theme_font_size_override("font_size", 12)
	milestone_strip.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	wrapper.add_child(milestone_strip)

	margin_parent.remove_child(card_grid)
	wrapper.add_child(card_grid)
	margin_parent.add_child(wrapper)


func _populate_card_library() -> void:
	_all_library_cards.clear()
	var seen_names: Dictionary = {}

	# 1. All 8 Basic Actions
	for basic_card: ActionData in ClassFactory.get_basic_actions():
		_append_unique_card(_all_library_cards, seen_names, basic_card)

	# 2. All Class Starter Actions (active playable classes)
	var class_order: Array[CharacterData.ClassType] = ClassFactory.get_playable_classes()
	for ctype: CharacterData.ClassType in class_order:
		if not ClassFactory.class_registry.has(ctype):
			continue
		var class_def: ClassDefinition = ClassFactory.class_registry[ctype]
		if class_def == null:
			continue
		for starter_card: ActionData in class_def.starting_deck:
			_append_unique_card(_all_library_cards, seen_names, starter_card)

	# 3. All Skill Tree Actions
	var all_ids: Array = ClassFactory.ID_TO_NAME_MAP.keys()
	all_ids.sort()
	for id: int in all_ids:
		if id in ClassFactory.CLASS_ROOT_IDS:
			continue
		var card_name: String = ClassFactory.ID_TO_NAME_MAP[id]
		var card_data: ActionData = ClassFactory.find_action_resource(card_name)
		_append_unique_card(_all_library_cards, seen_names, card_data)

	_render_filtered_library()


func _render_filtered_library() -> void:
	for c: Node in card_grid.get_children():
		c.queue_free()

	var shown: int = 0
	for card_data: ActionData in _all_library_cards:
		if _lib_filter_mode == 1 and card_data.type != ActionData.Type.OFFENCE:
			continue
		if _lib_filter_mode == 2 and card_data.type != ActionData.Type.DEFENCE:
			continue
		if _lib_filter_mode == 3 and not card_data.is_super:
			continue
		if _lib_filter_mode == 4 and not card_data.is_basic:
			continue
		if _lib_search_text != "":
			var hay: String = (card_data.display_name + " " + card_data.description).to_lower()
			if not hay.contains(_lib_search_text):
				continue

		var display: Control = CARD_SCENE.instantiate() as Control
		card_grid.add_child(display)
		display.set_card_data(card_data)
		display.custom_minimum_size = Vector2(200, 280)
		display.scale = Vector2(0.8, 0.8)
		var is_owned: bool = CardCollectionStore.is_card_owned(card_data.display_name)
		var is_foil: bool = CardCollectionStore.is_card_foil(card_data.display_name)
		if not is_owned:
			display.modulate = Color(0.62, 0.64, 0.72, 0.92)
		var col_badge: Label = Label.new()
		col_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_badge.position = Vector2(10.0, 6.0)
		col_badge.z_index = 10
		col_badge.add_theme_font_size_override("font_size", 11)
		col_badge.add_theme_color_override("font_outline_color", Color.BLACK)
		col_badge.add_theme_constant_override("outline_size", 3)
		if is_foil:
			col_badge.text = "✦ FOIL"
			col_badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
		elif is_owned:
			col_badge.text = "OWNED"
			col_badge.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
		else:
			col_badge.text = "LOCKED"
			col_badge.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
		display.add_child(col_badge)
		shown += 1

	if _lib_count_lbl:
		_lib_count_lbl.text = "%d / %d" % [shown, _all_library_cards.size()]
	for fval_key: int in _lib_filter_btns:
		var btn: Button = _lib_filter_btns[fval_key] as Button
		if btn != null:
			btn.modulate = Color(1.0, 0.92, 0.65) if fval_key == _lib_filter_mode else Color(0.78, 0.78, 0.78)

func _append_unique_card(target: Array[ActionData], seen: Dictionary, card: ActionData) -> void:
	if card == null:
		return
	var key: String = card.display_name.to_lower()
	if seen.has(key):
		return
	seen[key] = true
	target.append(card)

func _on_back_pressed() -> void:
	if is_overlay:
		# Just close this window, don't restart the game!
		queue_free()
	else:
		# Go back to Main Menu
		SceneLoader.change_scene("res://Scenes/MainMenu.tscn")

func _build_classes_tab() -> void:
	if tab_container == null or tab_container.get_node_or_null("Classes") != null:
		return
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Classes"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	var anime_on: bool = true if SettingsManager == null else SettingsManager.is_anime_dlc_enabled()
	for info: Dictionary in CLASS_PASSIVES:
		if bool(info.get("dlc", false)) and not anime_on:
			continue
		var acc: Color = info["accent"] as Color
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(0.08, 0.095, 0.14, 0.94), acc, 0, 4, 12, 8))

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var cdef: ClassDefinition = ClassFactory.class_registry.get(info["type"] as CharacterData.ClassType) as ClassDefinition
		var port: TextureRect = TextureRect.new()
		port.custom_minimum_size = Vector2(54, 54)
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if cdef != null and cdef.portrait != null:
			port.texture = cdef.portrait
		hb.add_child(port)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		hb.add_child(info_vb)

		var hdr_hb: HBoxContainer = HBoxContainer.new()
		hdr_hb.add_theme_constant_override("separation", 10)
		info_vb.add_child(hdr_hb)

		var nm_lbl: Label = Label.new()
		nm_lbl.text = "%s  —  %s" % [str(info["name"]), str(info["passive"])]
		UITheme.apply_display_font(nm_lbl, 15)
		nm_lbl.add_theme_color_override("font_color", acc)
		hdr_hb.add_child(nm_lbl)

		var spc: Control = Control.new()
		spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_hb.add_child(spc)

		var stat_lbl: Label = Label.new()
		stat_lbl.text = str(info["stats"])
		UITheme.apply_display_font(stat_lbl, 12)
		stat_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		hdr_hb.add_child(stat_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = str(info["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		info_vb.add_child(desc_lbl)

		vb.add_child(card)

	tab_container.add_child(scroll)


func _populate_section(container: Control, data: Dictionary) -> void:
	if container is VBoxContainer:
		(container as VBoxContainer).add_theme_constant_override("separation", 8)
	for key: String in data:
		var text_value: String = str(data[key])

		var entry_card: PanelContainer = PanelContainer.new()
		entry_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = Color(0.10, 0.10, 0.10, 0.92)
		st.border_color = Color(0.24, 0.24, 0.24, 1.0)
		st.set_border_width_all(1)
		st.border_width_left = 3
		st.set_corner_radius_all(4)
		st.content_margin_left = 14
		st.content_margin_right = 14
		st.content_margin_top = 10
		st.content_margin_bottom = 10
		entry_card.add_theme_stylebox_override("panel", st)

		var l: RichTextLabel = RichTextLabel.new()
		l.bbcode_enabled = true
		l.text = "[b][color=#f0d060]" + key + "[/color][/b]\n" + text_value
		l.fit_content = true
		l.scroll_active = false
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry_card.add_child(l)

		container.add_child(entry_card)
