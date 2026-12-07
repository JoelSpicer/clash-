extends Control

const EVENT_IDS: Array[String] = [
	"medic",
	"bookie",
	"sensei",
	"scrap_dealer",
	"rival_locker",
	"sponsor_scout",
	"black_market_tape",
	"dojo_shrine",
	"street_sparring",
	"ring_announcer",
	"underground_cage",
	"subway_busker",
	"rooftop_meditation",
	"colosseum_scout",
	"nutritionist_van",
	"veteran_cornerman",
]

@onready var title_label: Label = $VBoxContainer/TitleLabel
@onready var desc_label: RichTextLabel = $VBoxContainer/DescriptionLabel
@onready var btn_a: Button = $VBoxContainer/OptionA
@onready var btn_b: Button = $VBoxContainer/OptionB
@onready var btn_c: Button = $VBoxContainer/OptionC

var current_event_id: String = ""
var _event_resolved: bool = false
var _finishing: bool = false
var _status_strip: Label = null


func _ready() -> void:
	_apply_dark_theme_polish()
	current_event_id = EVENT_IDS.pick_random()
	_load_event(current_event_id)
	_refresh_status_strip()

	btn_a.pressed.connect(func() -> void: _on_option_selected(1))
	btn_b.pressed.connect(func() -> void: _on_option_selected(2))
	btn_c.pressed.connect(func() -> void: _on_option_selected(3))


func _apply_dark_theme_polish() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.name = "DarkBackdrop"
	bg.color = Color(0.045, 0.045, 0.045, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)

	var vb: VBoxContainer = $VBoxContainer as VBoxContainer
	if vb != null:
		vb.add_theme_constant_override("separation", 14)

		var tag: Label = Label.new()
		tag.text = "— CIRCUIT ENCOUNTER —"
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_color", Color(0.68, 0.68, 0.68))
		vb.add_child(tag)
		vb.move_child(tag, 0)

		_status_strip = Label.new()
		_status_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_status_strip.add_theme_font_size_override("font_size", 14)
		_status_strip.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
		vb.add_child(_status_strip)
		vb.move_child(_status_strip, 2)

	if desc_label != null:
		desc_label.bbcode_enabled = true
		desc_label.fit_content = true

	for b: Button in [btn_a, btn_b, btn_c]:
		if b != null:
			b.custom_minimum_size = Vector2(0, 48)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _refresh_status_strip() -> void:
	if _status_strip == null:
		return
	var p1: CharacterData = RunManager.player_run_data
	if p1 == null:
		_status_strip.visible = false
		return
	var tokens: int = RunManager.meta_data.circuit_tokens if RunManager.meta_data != null else 0
	_status_strip.text = "HP: %d / %d   ·   SP: %d   ·   Rerolls: %d   ·   Tokens: %dT" % [
		p1.current_hp, p1.max_hp, p1.max_sp, RunManager.current_rerolls, tokens
	]
	_status_strip.visible = true


func _load_event(id: String) -> void:
	match id:
		"medic":
			title_label.text = "THE BACK-ALLEY MEDIC"
			desc_label.text = "A shady doctor leans out of a doorway. [i]'Rough fight, champ? I can patch you up. Or, if you're feeling brave, I have experimental supplements.'[/i]"
			btn_a.text = "[HEAL] PATCH UP — Restore 3 HP"
			btn_b.text = "[RISK] TAKE SUPPLEMENTS — +1 Max SP, start next fight Injured"
			btn_c.text = "[SAFE] WALK AWAY — Keep your condition"

		"bookie":
			title_label.text = "THE UNDERGROUND BOOKIE"
			desc_label.text = "A slick promoter flashes a stack of Circuit chips behind the bleachers. [i]'Odds are against you next round. Bet on yourself — or buy bracket intel?'[/i]"
			btn_a.text = "[TOKENS / RISK] BET ON YOURSELF — +3 Circuit Tokens, start next fight Injured"
			btn_b.text = "[INTEL] BUY BRACKET INTEL — +1 Reward Reroll for this run"
			btn_c.text = "[SAFE] PASS — Walk away cleanly"

		"sensei":
			title_label.text = "THE WANDERING SENSEI"
			desc_label.text = "An old martial artist watches you warm up in silence. [i]'Your stance has potential, fighter. Sweat now, or breathe — choose your discipline.'[/i]"
			btn_a.text = "[TRAIN] SPARRING DRILL — +1 Max HP, lose 2 current HP"
			btn_b.text = "[TRAIN] BREATHING MEDITATION — +1 Max SP, lose 1 current HP"
			btn_c.text = "[HEAL] BOW & REST — Restore 2 HP"

		"scrap_dealer":
			title_label.text = "THE SCRAP DEALER"
			desc_label.text = "A hooded tinkerer pops open a crate of battle-worn gear. [i]'No refunds. Pay in blood for mystery kit, or trade a bruise for Circuit Tokens.'[/i]"
			btn_a.text = "[GEAR / RISK] MYSTERY GEAR — Random unowned Equipment, lose 3 current HP"
			btn_b.text = "[TOKENS] QUICK TRADE — +2 Circuit Tokens, lose 1 current HP"
			btn_c.text = "[SAFE] LEAVE — Keep your health"

		"rival_locker":
			title_label.text = "THE RIVAL'S LOCKER"
			desc_label.text = "You spot an unlocked locker packed with high-grade training supplies — nobody's around."
			btn_a.text = "[STAT] GRAB STAMINA SERUM — +1 Max SP if HP > 2, else Restore 2 HP"
			btn_b.text = "[STAT] GRAB IRON SUPPLEMENTS — +1 Max HP"
			btn_c.text = "[TOKENS] LEAVE IT ALONE — +1 Circuit Token for sportsmanship"

		"sponsor_scout":
			title_label.text = "THE SPONSOR SCOUT"
			desc_label.text = "A corporate talent scout leans against the tunnel rail with a tablet. [i]'Impressive tape. Sign a quick promo spot, or test our prototype gear?'[/i]"
			btn_a.text = "[GEAR / RISK] TEST PROTOTYPE — Random unowned Equipment, lose 2 current HP"
			btn_b.text = "[TOKENS] SIGN PROMO — +2 Circuit Tokens and +1 Reward Reroll"
			btn_c.text = "[HEAL] RECOVERY LOUNGE — Restore 2 HP"

		"black_market_tape":
			title_label.text = "THE BLACK-MARKET TAPE"
			desc_label.text = "A ringside technician offers a bootleg reel of your next opponent's habits. [i]'Two tokens for the full breakdown, or drill the footwork yourself.'[/i]"
			btn_a.text = "[STAT] STUDY FULL REEL — Spend 2 Tokens for +1 Max SP (free +1 Reroll if < 2T)"
			btn_b.text = "[TRAIN] DRILL FOOTWORK — +1 Max HP, lose 1 current HP"
			btn_c.text = "[TOKENS] DECLINE & REPORT — +1 Circuit Token"

		"dojo_shrine":
			title_label.text = "THE QUIET SHRINE"
			desc_label.text = "Incense drifts across a tucked-away wooden shrine between bouts. The silence steadies your breathing."
			btn_a.text = "[HEAL] DEEP MEDITATION — Full HP heal if <= 50% HP, else Restore 3 HP"
			btn_b.text = "[RISK] VOW OF IRON — +1 Max HP & +1 Max SP, start next fight Injured"
			btn_c.text = "[TOKENS] LEAVE OFFERING — +2 Circuit Tokens"

		"street_sparring":
			title_label.text = "ALLEYWAY SPARRING"
			desc_label.text = "A crew of local fighters beckons you toward a chalk circle under the overpass. [i]'One rough round — sharpen your chin or test your lungs.'[/i]"
			btn_a.text = "[TRAIN / RISK] HARD BOUT — +2 Max HP, lose 3 current HP"
			btn_b.text = "[TRAIN] STAMINA SPRINT — +1 Max SP, lose 1 current HP"
			btn_c.text = "[HEAL] SHADOWBOX — Restore 2 HP and +1 Reward Reroll"

		"ring_announcer":
			title_label.text = "THE RING ANNOUNCER"
			desc_label.text = "A spotlight swings onto you backstage. [i]'Live mic, fighter! Cut a wild promo for the crowd, or keep it short and stay locked in.'[/i]"
			btn_a.text = "[TOKENS / RISK] CUT A HEEL PROMO — +3 Circuit Tokens & +1 Reroll, start next fight Injured"
			btn_b.text = "[HEAL] THANK THE FANS — Restore 3 HP and +1 Circuit Token"
			btn_c.text = "[STAT] STAY LOCKED IN — +1 Max HP"

		"underground_cage":
			title_label.text = "UNDERGROUND CAGE EXHIBITION"
			desc_label.text = "A promoter slips you a pass to an unsanctioned 4-slot steel cage bout behind the arena."
			btn_a.text = "[GEAR / RISK] STEP IN THE CAGE — Lose 2 HP, gain random Equipment"
			btn_b.text = "[TOKENS] CALL THE BOUT — Gain +2 Circuit Tokens"
			btn_c.text = "[SAFE] WATCH FROM THE RAILS — Gain +1 Reward Reroll"

		"subway_busker":
			title_label.text = "MIDNIGHT SUBWAY BUSKER"
			desc_label.text = "On the late train back to the hotel, a retired champion plays a hypnotic rhythm that steadies your breathing."
			btn_a.text = "[STAT] MATCH THE RHYTHM — +1 Max SP (lose 1 HP)"
			btn_b.text = "[HEAL] REST ON THE BENCH — Restore +3 HP"
			btn_c.text = "[TOKENS] TIP THE BUSKER — Gain +2 Rerolls"

		"rooftop_meditation":
			title_label.text = "ROOFTOP STORM MEDITATION"
			desc_label.text = "Rain lashes the helipad above the gym. Standing your ground in the gale tests your stance."
			btn_a.text = "[STAT] ENDURE THE GALE — +2 Max HP, start next fight Injured"
			btn_b.text = "[HEAL] CATCH YOUR BREATH — Restore +2 HP and +1 Reroll"
			btn_c.text = "[TOKENS] SCOUT THE SKYLINE — Gain +2 Circuit Tokens"

		"colosseum_scout":
			title_label.text = "COLOSSEUM TALENT SCOUT"
			desc_label.text = "A championship scout offers a contract bonus if you demonstrate your gear and composure."
			btn_a.text = "[GEAR] ACCEPT GEAR GRANT — Gain random Equipment (lose 2 HP)"
			btn_b.text = "[TOKENS] SIGN APPEARANCE FEE — Gain +3 Circuit Tokens"
			btn_c.text = "[HEAL] USE VIP LOUNGE — Restore to Full HP"

		"nutritionist_van":
			title_label.text = "PRO NUTRITIONIST VAN"
			desc_label.text = "A sleek recovery van is parked outside the locker room offering tailored fighter blends."
			btn_a.text = "[HEAL] RECOVERY SHAKE — Restore +4 HP"
			btn_b.text = "[STAT] ENDURANCE PROTOCOL — +1 Max HP & +1 Reroll (lose 1 HP)"
			btn_c.text = "[STAT] STAMINA BLEND — +1 Max SP (lose 1 HP)"

		"veteran_cornerman":
			title_label.text = "VETERAN CORNERMAN"
			desc_label.text = "A grizzled cutman wraps your hands and shares notes on the bracket's toughest bosses."
			btn_a.text = "[REROLLS] STUDY BOSS TAPES — Gain +2 Reward Rerolls & +1 Circuit Token"
			btn_b.text = "[STAT] IRON WRAP TECHNIQUE — +1 Max HP"
			btn_c.text = "[HEAL] ICE & TAPE — Restore +3 HP"


func _on_option_selected(choice: int) -> void:
	if _finishing:
		return

	if _event_resolved:
		_finish_event()
		return

	var p1: CharacterData = RunManager.player_run_data
	if p1 == null:
		_show_outcome("No active run data found.")
		return

	AudioManager.play_sfx("ui_confirm")
	var outcome: String = ""

	match current_event_id:
		"medic":
			match choice:
				1:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 3, p1.max_hp)
					outcome = "The medic patches your bruises. Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]
				2:
					var drugs: EquipmentData = EquipmentData.new()
					drugs.item_name = "Experimental Supplements"
					drugs.description = "+1 Max SP. Side effects include sweating and tunnel vision."
					drugs.bonus_max_sp = 1
					RunManager.grant_equipment(p1, drugs, true)
					RunManager.next_fight_statuses.append("Injured")
					outcome = "Your pulse spikes! Gained [color=#66ccff]+1 Max SP[/color] (now %d), but you'll start your next fight [color=#ff7777]Injured[/color]." % p1.max_sp
				3:
					outcome = "You keep walking and save your luck for the ring."

		"bookie":
			match choice:
				1:
					RunManager.add_circuit_tokens(3)
					RunManager.next_fight_statuses.append("Injured")
					outcome = "The bookie pays out upfront! Gained [color=#ffcc44]+3 Circuit Tokens[/color], but the pressure leaves you [color=#ff7777]Injured[/color] next fight."
				2:
					RunManager.current_rerolls += 1
					outcome = "You study the scouting sheets. Gained [color=#66ccff]+1 Reward Reroll[/color] (total: %d)." % RunManager.current_rerolls
				3:
					outcome = "You wave the bookie off and head back to the bracket."

		"sensei":
			match choice:
				1:
					p1.max_hp += 1
					p1.current_hp = maxi(1, p1.current_hp - 2)
					outcome = "Brutal sparring pays off! Gained [color=#66ff99]+1 Max HP[/color] (now %d/%d)." % [p1.current_hp, p1.max_hp]
				2:
					p1.max_sp += 1
					p1.current_sp = p1.max_sp
					p1.current_hp = maxi(1, p1.current_hp - 1)
					outcome = "Your focus sharpens. Gained [color=#66ccff]+1 Max SP[/color] (now %d) at the cost of 1 HP (%d/%d)." % [p1.max_sp, p1.current_hp, p1.max_hp]
				3:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 2, p1.max_hp)
					outcome = "You share a quiet moment of recovery. Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]

		"scrap_dealer":
			match choice:
				1:
					p1.current_hp = maxi(1, p1.current_hp - 3)
					outcome = _grant_random_equipment_or_tokens(p1, 4)
				2:
					p1.current_hp = maxi(1, p1.current_hp - 1)
					RunManager.add_circuit_tokens(2)
					outcome = "Deal struck. Gained [color=#ffcc44]+2 Circuit Tokens[/color] (HP: %d/%d)." % [p1.current_hp, p1.max_hp]
				3:
					outcome = "You pass on the shady crate and keep moving."

		"rival_locker":
			match choice:
				1:
					if p1.current_hp > 2:
						p1.max_sp += 1
						p1.current_sp = p1.max_sp
						outcome = "You pocket the stamina serum. Gained [color=#66ccff]+1 Max SP[/color] (now %d)!" % p1.max_sp
					else:
						var before: int = p1.current_hp
						p1.current_hp = mini(p1.current_hp + 2, p1.max_hp)
						outcome = "Running low on health, you grab the medkit instead. Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]
				2:
					p1.max_hp += 1
					p1.current_hp = mini(p1.current_hp + 1, p1.max_hp)
					outcome = "Solid iron supplements! Gained [color=#66ff99]+1 Max HP[/color] (%d/%d)." % [p1.current_hp, p1.max_hp]
				3:
					RunManager.add_circuit_tokens(1)
					outcome = "You shut the locker cleanly. A passing official nods and tosses you [color=#ffcc44]+1 Circuit Token[/color]."

		"sponsor_scout":
			match choice:
				1:
					p1.current_hp = maxi(1, p1.current_hp - 2)
					outcome = _grant_random_equipment_or_tokens(p1, 4)
				2:
					RunManager.add_circuit_tokens(2)
					RunManager.current_rerolls += 1
					outcome = "Quick photo-op complete! Gained [color=#ffcc44]+2 Circuit Tokens[/color] and [color=#66ccff]+1 Reward Reroll[/color]."
				3:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 2, p1.max_hp)
					outcome = "Ice packs and quiet recovery. Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]

		"black_market_tape":
			match choice:
				1:
					if RunManager.meta_data != null and RunManager.meta_data.circuit_tokens >= 2:
						RunManager.meta_data.circuit_tokens -= 2
						RunManager._save_global_data()
						p1.max_sp += 1
						p1.current_sp = p1.max_sp
						outcome = "You break down every tell on tape! Spent 2 Tokens for [color=#66ccff]+1 Max SP[/color] (now %d)." % p1.max_sp
					else:
						RunManager.current_rerolls += 1
						outcome = "Short on tokens, you skim the highlights instead. Gained [color=#66ccff]+1 Reward Reroll[/color]."
				2:
					p1.max_hp += 1
					p1.current_hp = maxi(1, p1.current_hp - 1)
					outcome = "Crisp shadow-drills pay off! Gained [color=#66ff99]+1 Max HP[/color] (%d/%d)." % [p1.current_hp, p1.max_hp]
				3:
					RunManager.add_circuit_tokens(1)
					outcome = "Officials appreciate the clean tip. Gained [color=#ffcc44]+1 Circuit Token[/color]."

		"dojo_shrine":
			match choice:
				1:
					var before: int = p1.current_hp
					if p1.current_hp * 2 <= p1.max_hp:
						p1.current_hp = p1.max_hp
					else:
						p1.current_hp = mini(p1.current_hp + 3, p1.max_hp)
					outcome = "Calm returns to your body. Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]
				2:
					p1.max_hp += 1
					p1.max_sp += 1
					p1.current_sp = p1.max_sp
					RunManager.next_fight_statuses.append("Injured")
					outcome = "A fierce vow! Gained [color=#66ff99]+1 Max HP[/color] and [color=#66ccff]+1 Max SP[/color], but you start the next bout [color=#ff7777]Injured[/color]."
				3:
					RunManager.add_circuit_tokens(2)
					outcome = "A quiet blessing finds your corner. Gained [color=#ffcc44]+2 Circuit Tokens[/color]."

		"street_sparring":
			match choice:
				1:
					p1.max_hp += 2
					p1.current_hp = maxi(1, p1.current_hp - 3)
					outcome = "You traded heavy leather and walked out tougher! Gained [color=#66ff99]+2 Max HP[/color] (%d/%d)." % [p1.current_hp, p1.max_hp]
				2:
					p1.max_sp += 1
					p1.current_sp = p1.max_sp
					p1.current_hp = maxi(1, p1.current_hp - 1)
					outcome = "Lung-burning sprints pay off! Gained [color=#66ccff]+1 Max SP[/color] (now %d, HP %d/%d)." % [p1.max_sp, p1.current_hp, p1.max_hp]
				3:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 2, p1.max_hp)
					RunManager.current_rerolls += 1
					outcome = "Loose and sharp. Restored [color=#66ff99]+%d HP[/color] and gained [color=#66ccff]+1 Reward Reroll[/color]." % (p1.current_hp - before)

		"ring_announcer":
			match choice:
				1:
					RunManager.add_circuit_tokens(3)
					RunManager.current_rerolls += 1
					RunManager.next_fight_statuses.append("Injured")
					outcome = "The arena erupts! Gained [color=#ffcc44]+3 Circuit Tokens[/color] & [color=#66ccff]+1 Reroll[/color], but the hype leaves you [color=#ff7777]Injured[/color] next fight."
				2:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 3, p1.max_hp)
					RunManager.add_circuit_tokens(1)
					outcome = "The crowd cheers you on. Restored [color=#66ff99]+%d HP[/color] and gained [color=#ffcc44]+1 Circuit Token[/color]." % (p1.current_hp - before)
				3:
					p1.max_hp += 1
					p1.current_hp = mini(p1.current_hp + 1, p1.max_hp)
					outcome = "All business. Gained [color=#66ff99]+1 Max HP[/color] (%d/%d)." % [p1.current_hp, p1.max_hp]

		"underground_cage":
			match choice:
				1:
					p1.current_hp = maxi(1, p1.current_hp - 2)
					outcome = _grant_random_equipment_or_tokens(p1, 3)
				2:
					RunManager.add_circuit_tokens(2)
					outcome = "Sharp ringside commentary! Gained [color=#ffcc44]+2 Circuit Tokens[/color]."
				3:
					RunManager.current_rerolls += 1
					outcome = "You picked up a few cage tricks. Gained [color=#66ccff]+1 Reward Reroll[/color]."

		"subway_busker":
			match choice:
				1:
					p1.max_sp += 1
					p1.current_sp = p1.max_sp
					p1.current_hp = maxi(1, p1.current_hp - 1)
					outcome = "Your tempo locks in! Gained [color=#66ccff]+1 Max SP[/color] (now %d, HP %d/%d)." % [p1.max_sp, p1.current_hp, p1.max_hp]
				2:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 3, p1.max_hp)
					outcome = "A calm midnight ride. Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]
				3:
					RunManager.current_rerolls += 2
					outcome = "Good karma pays off! Gained [color=#66ccff]+2 Reward Rerolls[/color]."

		"rooftop_meditation":
			match choice:
				1:
					p1.max_hp += 2
					p1.current_hp = mini(p1.current_hp + 2, p1.max_hp)
					RunManager.next_fight_statuses.append("Injured")
					outcome = "You outlasted the storm! Gained [color=#66ff99]+2 Max HP[/color], but start next fight [color=#ff7777]Injured[/color]."
				2:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 2, p1.max_hp)
					RunManager.current_rerolls += 1
					outcome = "Cool air clears your head. Restored [color=#66ff99]+%d HP[/color] & [color=#66ccff]+1 Reroll[/color]." % (p1.current_hp - before)
				3:
					RunManager.add_circuit_tokens(2)
					outcome = "Spotted a sponsor drone overhead! Gained [color=#ffcc44]+2 Circuit Tokens[/color]."

		"colosseum_scout":
			match choice:
				1:
					p1.current_hp = maxi(1, p1.current_hp - 2)
					outcome = _grant_random_equipment_or_tokens(p1, 4)
				2:
					RunManager.add_circuit_tokens(3)
					outcome = "Contract inked! Gained [color=#ffcc44]+3 Circuit Tokens[/color]."
				3:
					var before: int = p1.current_hp
					p1.current_hp = p1.max_hp
					outcome = "Full VIP recovery! Restored [color=#66ff99]+%d HP[/color] (Full HP %d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]

		"nutritionist_van":
			match choice:
				1:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 4, p1.max_hp)
					outcome = "Top-shelf recovery! Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]
				2:
					p1.max_hp += 1
					p1.current_hp = maxi(1, p1.current_hp - 1)
					RunManager.current_rerolls += 1
					outcome = "Endurance upgraded! Gained [color=#66ff99]+1 Max HP[/color] & [color=#66ccff]+1 Reroll[/color]."
				3:
					p1.max_sp += 1
					p1.current_sp = p1.max_sp
					p1.current_hp = maxi(1, p1.current_hp - 1)
					outcome = "Stamina surged! Gained [color=#66ccff]+1 Max SP[/color] (now %d)." % p1.max_sp

		"veteran_cornerman":
			match choice:
				1:
					RunManager.current_rerolls += 2
					RunManager.add_circuit_tokens(1)
					outcome = "Crystal-clear scouting! Gained [color=#66ccff]+2 Rerolls[/color] & [color=#ffcc44]+1 Circuit Token[/color]."
				2:
					p1.max_hp += 1
					p1.current_hp = mini(p1.current_hp + 1, p1.max_hp)
					outcome = "Rock-solid wraps! Gained [color=#66ff99]+1 Max HP[/color] (%d/%d)." % [p1.current_hp, p1.max_hp]
				3:
					var before: int = p1.current_hp
					p1.current_hp = mini(p1.current_hp + 3, p1.max_hp)
					outcome = "Swelling gone. Restored [color=#66ff99]+%d HP[/color] (%d/%d)." % [p1.current_hp - before, p1.current_hp, p1.max_hp]

	RunManager.check_danger_state()
	# Mark node completed BEFORE saving so pausing/reloading on the outcome screen cannot farm the event
	RunManager.complete_current_node_and_save()
	_refresh_status_strip()
	_show_outcome(outcome)


func _grant_random_equipment_or_tokens(p1: CharacterData, fallback_tokens: int) -> String:
	var unowned: Array[EquipmentData] = RunManager.get_unowned_equipment(p1)
	if not unowned.is_empty():
		var reward_eq: EquipmentData = unowned.pick_random()
		RunManager.grant_equipment(p1, reward_eq, true)
		return "You acquired [color=#ffcc44]%s[/color] (%s)! Current HP: %d/%d." % [reward_eq.item_name, reward_eq.description, p1.current_hp, p1.max_hp]
	RunManager.add_circuit_tokens(fallback_tokens)
	return "You already own everything in the crate! Received [color=#ffcc44]+%d Circuit Tokens[/color] instead." % fallback_tokens


func _show_outcome(text: String) -> void:
	_event_resolved = true
	desc_label.text = text
	if DisplayServer.get_name() != "headless":
		desc_label.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(desc_label, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	btn_a.text = "CONTINUE TO MAP"
	btn_b.visible = false
	btn_c.visible = false


func _finish_event() -> void:
	_finishing = true
	btn_a.disabled = true
	AudioManager.play_sfx("ui_click")
	if RunManager.pending_league_victory:
		RunManager.handle_league_victory()
	else:
		SceneLoader.change_scene("res://Scenes/TournamentMap.tscn")
