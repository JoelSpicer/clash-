class_name FightTapeStore
extends RefCounted

const SAVE_PATH: String = "user://fight_tapes.json"
const MAX_TAPES: int = 5
const TAPE_PREFIX: String = "TAPE1:"


static func begin_tape(
	p1_name: String,
	p1_class: String,
	p1_max_hp: int,
	p1_max_sp: int,
	p2_name: String,
	p2_class: String,
	p2_max_hp: int,
	p2_max_sp: int,
	env_name: String,
	total_mom: int
) -> Dictionary:
	return {
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"env": env_name,
		"total_mom": maxi(2, total_mom),
		"p1_name": p1_name,
		"p1_class": p1_class,
		"p1_max_hp": maxi(1, p1_max_hp),
		"p1_max_sp": maxi(1, p1_max_sp),
		"p2_name": p2_name,
		"p2_class": p2_class,
		"p2_max_hp": maxi(1, p2_max_hp),
		"p2_max_sp": maxi(1, p2_max_sp),
		"winner_id": 0,
		"turning_point_clash": 0,
		"clashes": [],
	}


static func record_clash(tape: Dictionary, entry: Dictionary) -> void:
	if tape.is_empty():
		return
	var clashes: Array = tape.get("clashes", [])
	var item: Dictionary = entry.duplicate(true)
	item["clash"] = clashes.size() + 1
	clashes.append(item)
	tape["clashes"] = clashes


static func compute_turning_point(tape: Dictionary) -> int:
	var clashes: Array = tape.get("clashes", [])
	if clashes.is_empty():
		return 0
	var best_clash: int = 1
	var best_score: int = -1
	for c_var: Variant in clashes:
		if not (c_var is Dictionary):
			continue
		var c: Dictionary = c_var as Dictionary
		var score: int = int(c.get("p1_dmg", 0)) * 3 + int(c.get("p2_dmg", 0)) * 3
		score += absi(int(c.get("post_mom", 0)) - int(c.get("pre_mom", 0)))
		var tags: Array = c.get("tags", [])
		for t: Variant in tags:
			var ts: String = str(t)
			if ts in ["PARRY", "REVERSAL", "WALL CRUSH", "SUPER", "GUARD BREAK"]:
				score += 4
			elif ts == "KO":
				score += 2
		if score >= best_score:
			best_score = score
			best_clash = int(c.get("clash", 1))
	return best_clash


static func finish_and_save_tape(tape: Dictionary, winner_id: int, path: String = SAVE_PATH) -> Dictionary:
	if tape.is_empty():
		return {}
	tape["winner_id"] = winner_id
	tape["turning_point_clash"] = compute_turning_point(tape)

	# Avoid polluting user:// during headless balance simulations unless a custom test path is passed
	if DisplayServer.get_name() == "headless" and path == SAVE_PATH:
		return tape

	var tapes: Array[Dictionary] = load_tapes(path)
	tapes.push_front(tape.duplicate(true))
	while tapes.size() > MAX_TAPES:
		tapes.pop_back()
	save_tapes(tapes, path)
	return tape


static func save_tapes(tapes: Array[Dictionary], path: String = SAVE_PATH) -> bool:
	return preload("res://Scripts/Meta/SaveService.gd").write_json(path, tapes, "  ") == OK


static func load_tapes(path: String = SAVE_PATH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var parsed: Variant = preload("res://Scripts/Meta/SaveService.gd").read_json(path, [])
	if parsed is Array:
		for item: Variant in parsed:
			if item is Dictionary:
				out.append(item as Dictionary)
	return out


static func get_latest_tape(path: String = SAVE_PATH) -> Dictionary:
	var tapes: Array[Dictionary] = load_tapes(path)
	return tapes[0] if not tapes.is_empty() else {}


static func encode_tape_code(tape: Dictionary) -> String:
	if tape.is_empty():
		return ""
	var compact: Dictionary = {
		"v": 1,
		"env": str(tape.get("env", "Dojo")),
		"total_mom": int(tape.get("total_mom", 6)),
		"p1_name": str(tape.get("p1_name", "P1")),
		"p1_class": str(tape.get("p1_class", "Heavy")),
		"p1_max_hp": int(tape.get("p1_max_hp", 6)),
		"p1_max_sp": int(tape.get("p1_max_sp", 4)),
		"p2_name": str(tape.get("p2_name", "P2")),
		"p2_class": str(tape.get("p2_class", "Heavy")),
		"p2_max_hp": int(tape.get("p2_max_hp", 6)),
		"p2_max_sp": int(tape.get("p2_max_sp", 4)),
		"winner_id": int(tape.get("winner_id", 0)),
		"turning_point_clash": int(tape.get("turning_point_clash", 0)),
		"clashes": tape.get("clashes", []),
	}
	var raw_bytes: PackedByteArray = JSON.stringify(compact).to_utf8_buffer()
	return TAPE_PREFIX + Marshalls.raw_to_base64(raw_bytes)


static func decode_tape_code(raw_code: String) -> Dictionary:
	var trimmed: String = raw_code.strip_edges()
	if not trimmed.begins_with(TAPE_PREFIX):
		return { "ok": false, "error": "Code must start with %s" % TAPE_PREFIX }
	var b64: String = trimmed.substr(TAPE_PREFIX.length())
	if b64.is_empty():
		return { "ok": false, "error": "Empty replay payload." }
	var bytes: PackedByteArray = Marshalls.base64_to_raw(b64)
	if bytes.is_empty():
		return { "ok": false, "error": "Invalid Base64 replay code." }
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not (parsed is Dictionary):
		return { "ok": false, "error": "Malformed replay JSON." }
	var d: Dictionary = parsed as Dictionary
	if not d.has("p1_name") or not d.has("p2_name") or not (d.get("clashes") is Array):
		return { "ok": false, "error": "Replay is missing required match fields." }
	var tape: Dictionary = {
		"timestamp": "Imported",
		"env": str(d.get("env", "Dojo")),
		"total_mom": maxi(2, int(d.get("total_mom", 6))),
		"p1_name": str(d.get("p1_name", "P1")),
		"p1_class": str(d.get("p1_class", "Heavy")),
		"p1_max_hp": maxi(1, int(d.get("p1_max_hp", 6))),
		"p1_max_sp": maxi(1, int(d.get("p1_max_sp", 4))),
		"p2_name": str(d.get("p2_name", "P2")),
		"p2_class": str(d.get("p2_class", "Heavy")),
		"p2_max_hp": maxi(1, int(d.get("p2_max_hp", 6))),
		"p2_max_sp": maxi(1, int(d.get("p2_max_sp", 4))),
		"winner_id": int(d.get("winner_id", 0)),
		"turning_point_clash": int(d.get("turning_point_clash", 0)),
		"clashes": (d.get("clashes", []) as Array).duplicate(true),
	}
	if int(tape["turning_point_clash"]) <= 0:
		tape["turning_point_clash"] = compute_turning_point(tape)
	return { "ok": true, "tape": tape }


static func infer_clash_choreography(entry: Dictionary, total_mom: int = 8) -> Dictionary:
	var half: int = int(maxi(2, total_mom) / 2.0)
	var pre_mom: int = int(entry.get("pre_mom", 0))
	var post_mom: int = int(entry.get("post_mom", 0))
	var p1_dmg: int = int(entry.get("p1_dmg", 0))
	var p2_dmg: int = int(entry.get("p2_dmg", 0))

	if entry.has("outcome"):
		var wc: int = int(entry.get("wall_crush", 0))
		return {
			"winner_id": int(entry.get("winner_id", 1)),
			"initiator_id": int(entry.get("initiator_id", 0)),
			"is_initial_clash": pre_mom == 0,
			"p1_active": true,
			"p2_active": true,
			"p1_hits": int(entry.get("p1_hits", 1)),
			"p2_hits": int(entry.get("p2_hits", 1)),
			"p1_dmg": p1_dmg,
			"p2_dmg": p2_dmg,
			"p1_blocked": bool(entry.get("p1_blocked", false)),
			"p2_blocked": bool(entry.get("p2_blocked", false)),
			"p1_guard_broken": bool(entry.get("p1_guard_broken", false)),
			"p2_guard_broken": bool(entry.get("p2_guard_broken", false)),
			"p1_parry": bool(entry.get("p1_parry", false)),
			"p2_parry": bool(entry.get("p2_parry", false)),
			"p1_dodged": bool(entry.get("p1_dodged", false)),
			"p2_dodged": bool(entry.get("p2_dodged", false)),
			"p1_reversal": bool(entry.get("p1_rev", false)),
			"p2_reversal": bool(entry.get("p2_rev", false)),
			"p1_retaliated": int(entry.get("p1_retal", 0)),
			"p2_retaliated": int(entry.get("p2_retal", 0)),
			"wall_crush_target": wc,
			"pre_mom": pre_mom,
			"post_mom": post_mom,
			"p1_feint": bool(entry.get("p1_feint", false)),
			"p2_feint": bool(entry.get("p2_feint", false)),
			"fatal": "KO" in (entry.get("tags", []) as Array),
			"outcome_kind": str(entry.get("outcome", "positioning")),
		}

	var tags: Array = entry.get("tags", []) as Array
	var tag_set: Dictionary = {}
	for t: Variant in tags:
		tag_set[str(t).to_upper()] = true
	var headline_up: String = str(entry.get("headline", "")).to_upper()

	var initiator_id: int = 0
	if pre_mom > 0:
		initiator_id = 1 if pre_mom <= half else 2
	elif p1_dmg > 0 and p2_dmg == 0:
		initiator_id = 1
	elif p2_dmg > 0 and p1_dmg == 0:
		initiator_id = 2
	elif post_mom > 0:
		initiator_id = 1 if post_mom <= half else 2

	var winner_id: int = initiator_id if initiator_id != 0 else (1 if post_mom <= half else 2)
	var wc_target: int = 0
	if tag_set.has("WALL CRUSH"):
		if post_mom <= 1 or pre_mom <= 1:
			wc_target = 2
		elif post_mom >= total_mom or pre_mom >= total_mom:
			wc_target = 1
		else:
			wc_target = 2 if initiator_id == 1 else 1

	var p1_parry: bool = false
	var p2_parry: bool = false
	if tag_set.has("PARRY"):
		if pre_mom > 0 and post_mom < pre_mom:
			p1_parry = true
		elif pre_mom > 0 and post_mom > pre_mom:
			p2_parry = true
		elif initiator_id == 2:
			p1_parry = true
		else:
			p2_parry = true

	var p1_rev: bool = false
	var p2_rev: bool = false
	if tag_set.has("REVERSAL"):
		if pre_mom > 0 and post_mom < pre_mom:
			p1_rev = true
		elif pre_mom > 0 and post_mom > pre_mom:
			p2_rev = true
		elif initiator_id == 2:
			p1_rev = true
		else:
			p2_rev = true

	var p1_dodged: bool = false
	var p2_dodged: bool = false
	if tag_set.has("DODGE"):
		if initiator_id == 2:
			p2_dodged = true
		else:
			p1_dodged = true

	var p1_gb: bool = false
	var p2_gb: bool = false
	if tag_set.has("GUARD BREAK"):
		if p2_dmg > 0 and p1_dmg == 0:
			p2_gb = true
		elif initiator_id == 2 and p1_dmg == 0:
			p2_gb = true
		else:
			p1_gb = true

	var p1_blk: bool = false
	var p2_blk: bool = false
	if headline_up.find("BLOCKED") != -1 and p1_dmg == 0 and p2_dmg == 0:
		if initiator_id == 2:
			p2_blk = true
		else:
			p1_blk = true

	var outcome_kind: String = "positioning"
	if wc_target != 0:
		outcome_kind = "wall_crush"
	elif p1_parry or p2_parry:
		outcome_kind = "parry"
	elif p1_rev or p2_rev:
		outcome_kind = "reversal"
	elif p1_dodged or p2_dodged:
		outcome_kind = "dodge"
	elif p1_gb or p2_gb:
		outcome_kind = "guard_break"
	elif p1_dmg > 0 and p2_dmg > 0:
		outcome_kind = "trade"
	elif p1_dmg > 0 or p2_dmg > 0:
		outcome_kind = "hit"
	elif p1_blk or p2_blk:
		outcome_kind = "block"

	return {
		"winner_id": winner_id,
		"initiator_id": initiator_id,
		"is_initial_clash": pre_mom == 0,
		"p1_active": true,
		"p2_active": true,
		"p1_hits": 1,
		"p2_hits": 1,
		"p1_dmg": p1_dmg,
		"p2_dmg": p2_dmg,
		"p1_blocked": p1_blk,
		"p2_blocked": p2_blk,
		"p1_guard_broken": p1_gb,
		"p2_guard_broken": p2_gb,
		"p1_parry": p1_parry,
		"p2_parry": p2_parry,
		"p1_dodged": p1_dodged,
		"p2_dodged": p2_dodged,
		"p1_reversal": p1_rev,
		"p2_reversal": p2_rev,
		"p1_retaliated": 0,
		"p2_retaliated": 0,
		"wall_crush_target": wc_target,
		"pre_mom": pre_mom,
		"post_mom": post_mom,
		"p1_feint": false,
		"p2_feint": false,
		"fatal": tag_set.has("KO"),
		"outcome_kind": outcome_kind,
	}


static func compute_compubox_stats(tape: Dictionary) -> Dictionary:
	var clashes: Array = tape.get("clashes", []) as Array
	var total_mom: int = maxi(2, int(tape.get("total_mom", 8)))
	var half: int = int(total_mom / 2.0)

	var p1_damage: int = 0
	var p2_damage: int = 0
	var p1_sig: int = 0
	var p2_sig: int = 0
	var ring_samples: int = 0
	var p1_ring_cnt: int = 0
	var p1_def_att: int = 0
	var p1_def_stops: int = 0
	var p2_def_att: int = 0
	var p2_def_stops: int = 0
	var p1_counters: int = 0
	var p2_counters: int = 0
	var p1_gbs: int = 0
	var p2_gbs: int = 0
	var p1_wcs: int = 0
	var p2_wcs: int = 0
	var total_discharges: int = 0
	var total_ambushes: int = 0
	var p1_run: int = 0
	var p2_run: int = 0
	var p1_best_run: int = 0
	var p2_best_run: int = 0

	for c_var: Variant in clashes:
		if not (c_var is Dictionary):
			continue
		var entry: Dictionary = c_var as Dictionary
		var ch: Dictionary = infer_clash_choreography(entry, total_mom)
		var d1: int = int(ch["p1_dmg"])
		var d2: int = int(ch["p2_dmg"])
		var init_id: int = int(ch["initiator_id"])
		var post_mom: int = int(ch["post_mom"])
		var wc_target: int = int(ch["wall_crush_target"])
		var p1_retal: int = int(ch["p1_retaliated"])
		var p2_retal: int = int(ch["p2_retaliated"])
		var kind: String = str(ch["outcome_kind"])

		p1_damage += d1
		p2_damage += d2
		if d1 > 0:
			p1_sig += 1
		if d2 > 0:
			p2_sig += 1

		if post_mom > 0:
			ring_samples += 1
			if post_mom <= half:
				p1_ring_cnt += 1

		var p1_stopped_p2: bool = false
		var p2_stopped_p1: bool = false
		if init_id == 2 or kind == "trade":
			p1_def_att += 1
			if d2 == 0 and wc_target != 1:
				p1_def_stops += 1
				p1_stopped_p2 = true
		if init_id == 1 or kind == "trade":
			p2_def_att += 1
			if d1 == 0 and wc_target != 2:
				p2_def_stops += 1
				p2_stopped_p1 = true

		var p1_countered: bool = bool(ch["p1_parry"]) or bool(ch["p2_dodged"]) or bool(ch["p1_reversal"]) or p2_retal > 0
		var p2_countered: bool = bool(ch["p2_parry"]) or bool(ch["p1_dodged"]) or bool(ch["p2_reversal"]) or p1_retal > 0
		if p1_countered:
			p1_counters += 1
		if p2_countered:
			p2_counters += 1

		if bool(ch["p1_guard_broken"]):
			p1_gbs += 1
		if bool(ch["p2_guard_broken"]):
			p2_gbs += 1
		if wc_target == 2:
			p1_wcs += 1
		elif wc_target == 1:
			p2_wcs += 1
		var e_tags: Array = entry.get("tags", []) as Array
		if "DISCHARGE" in e_tags:
			total_discharges += 1
		if "AMBUSH" in e_tags:
			total_ambushes += 1

		var p1_hurt: bool = (d2 > 0 or p1_retal > 0 or wc_target == 1)
		var p1_scored: bool = (d1 > 0 or p1_stopped_p2 or p1_countered or wc_target == 2)
		if p1_hurt:
			p1_run = 0
		elif p1_scored:
			p1_run += 1
			p1_best_run = maxi(p1_best_run, p1_run)

		var p2_hurt: bool = (d1 > 0 or p2_retal > 0 or wc_target == 2)
		var p2_scored: bool = (d2 > 0 or p2_stopped_p1 or p2_countered or wc_target == 1)
		if p2_hurt:
			p2_run = 0
		elif p2_scored:
			p2_run += 1
			p2_best_run = maxi(p2_best_run, p2_run)

	var p1_ring_pct: int = roundi(100.0 * float(p1_ring_cnt) / float(ring_samples)) if ring_samples > 0 else 50
	var p2_ring_pct: int = (100 - p1_ring_pct) if ring_samples > 0 else 50
	var p1_def_pct: int = roundi(100.0 * float(p1_def_stops) / float(p1_def_att)) if p1_def_att > 0 else 0
	var p2_def_pct: int = roundi(100.0 * float(p2_def_stops) / float(p2_def_att)) if p2_def_att > 0 else 0

	return {
		"total_clashes": clashes.size(),
		"p1_damage": p1_damage,
		"p2_damage": p2_damage,
		"total_discharges": total_discharges,
		"total_ambushes": total_ambushes,
		"p1_sig_strikes": p1_sig,
		"p2_sig_strikes": p2_sig,
		"p1_ring_control_pct": p1_ring_pct,
		"p2_ring_control_pct": p2_ring_pct,
		"p1_def_attempts": p1_def_att,
		"p1_def_stops": p1_def_stops,
		"p1_def_stop_pct": p1_def_pct,
		"p2_def_attempts": p2_def_att,
		"p2_def_stops": p2_def_stops,
		"p2_def_stop_pct": p2_def_pct,
		"p1_counters": p1_counters,
		"p2_counters": p2_counters,
		"p1_guard_breaks": p1_gbs,
		"p2_guard_breaks": p2_gbs,
		"p1_wall_crushes": p1_wcs,
		"p2_wall_crushes": p2_wcs,
		"p1_best_run": p1_best_run,
		"p2_best_run": p2_best_run,
	}


static func build_clash_breakdown(tape: Dictionary, clash_idx: int) -> Dictionary:
	var clashes: Array = tape.get("clashes", []) as Array
	if clash_idx < 0 or clash_idx >= clashes.size() or not (clashes[clash_idx] is Dictionary):
		return {
			"summary": "No clash data recorded.",
			"counterplay": "Play a match to populate ringside breakdown notes.",
			"accent": Color(0.65, 0.78, 0.92),
		}

	var entry: Dictionary = clashes[clash_idx] as Dictionary
	var total_mom: int = maxi(2, int(tape.get("total_mom", 8)))
	var ch: Dictionary = infer_clash_choreography(entry, total_mom)
	var p1n: String = str(tape.get("p1_name", "P1"))
	var p2n: String = str(tape.get("p2_name", "P2"))
	var p1c: String = str(entry.get("p1_card", "-"))
	var p2c: String = str(entry.get("p2_card", "-"))
	var pre_mom: int = int(ch["pre_mom"])
	var post_mom: int = int(ch["post_mom"])
	var mom_str: String = "Mom %d → %d" % [pre_mom, post_mom]
	var kind: String = str(ch["outcome_kind"])
	var d1: int = int(ch["p1_dmg"])
	var d2: int = int(ch["p2_dmg"])
	var init_id: int = int(ch["initiator_id"])

	var summary: String = ""
	var counterplay: String = ""
	var accent: Color = Color(0.0, 0.86, 0.98)

	match kind:
		"wall_crush":
			var victim_id: int = int(ch["wall_crush_target"])
			var victim_name: String = p1n if victim_id == 1 else p2n
			var presser_name: String = p2n if victim_id == 1 else p1n
			var v_card: String = p1c if victim_id == 1 else p2c
			summary = "Corner disaster! %s retreated with %s while pinned on the Wall, eating Wall Crush pressure (%s)." % [victim_name, v_card, mom_str]
			counterplay = "What Beat It: Never play Fall Back at the Wall — hold ground with Block, fish for a Parry/Reversal, or spend a fast Opener to fight off the ropes (%s stays trapped unless they push back)." % presser_name
			accent = Color(1.0, 0.30, 0.30)
		"parry":
			var parrier_id: int = 1 if bool(ch["p1_parry"]) else 2
			var parrier_name: String = p1n if parrier_id == 1 else p2n
			var attacker_name: String = p2n if parrier_id == 1 else p1n
			var p_card: String = p1c if parrier_id == 1 else p2c
			var a_card: String = p2c if parrier_id == 1 else p1c
			summary = "Clean read by %s! Timed %s right into %s's %s, shutting down the strike and stealing initiative (%s)." % [parrier_name, p_card, attacker_name, a_card, mom_str]
			counterplay = "What Beat It: A lower-Momentum Light jab or a Feint baits the Parry without handing over a big swing, keeping %s on the front foot." % attacker_name
			accent = Color(0.98, 0.78, 0.16)
		"reversal":
			var rev_id: int = 1 if bool(ch["p1_reversal"]) else 2
			var rev_name: String = p1n if rev_id == 1 else p2n
			var att_name: String = p2n if rev_id == 1 else p1n
			var r_card: String = p1c if rev_id == 1 else p2c
			summary = "Momentum flip! %s anchored with %s, absorbed the pressure, and hijacked Offence right out of %s's hands (%s)." % [rev_name, r_card, att_name, mom_str]
			counterplay = "What Beat It: Reversal only flips if Momentum actually crosses the line — push deeper with high-Momentum strikes or Guard Break before overcommitting."
			accent = Color(0.25, 0.96, 0.82)
		"dodge":
			var dodger_id: int = 2 if bool(ch["p1_dodged"]) else 1
			var dodger_name: String = p1n if dodger_id == 1 else p2n
			var att_name_d: String = p2n if dodger_id == 1 else p1n
			var d_card: String = p1c if dodger_id == 1 else p2c
			var a_card_d: String = p2c if dodger_id == 1 else p1c
			summary = "Total whiff! %s slipped cleanly past %s's %s using %s, erasing all incoming damage (%s)." % [dodger_name, att_name_d, a_card_d, d_card, mom_str]
			counterplay = "What Beat It: Dodge only clears attacks whose SP cost is ≤ Dodge Value — step up to a heavy-cost swing or a Feint combination to catch the evasion."
			accent = Color(0.35, 0.88, 1.0)
		"guard_break":
			var breaker_id: int = 1 if bool(ch["p1_guard_broken"]) else 2
			var breaker_name: String = p1n if breaker_id == 1 else p2n
			var victim_gb: String = p2n if breaker_id == 1 else p1n
			var b_card: String = p1c if breaker_id == 1 else p2c
			var b_dmg: int = d1 if breaker_id == 1 else d2
			summary = "Guard shattered! %s cracked straight through %s's high guard with %s for %d clean damage (%s)." % [breaker_name, victim_gb, b_card, b_dmg, mom_str]
			counterplay = "What Beat It: Static Block is food for Guard Break — %s needed Dodge (cost-evade) or Parry to punish the read instead of shelling up." % victim_gb
			accent = Color(1.0, 0.56, 0.16)
		"flurry":
			var f_att: int = init_id if init_id != 0 else (1 if d1 >= d2 else 2)
			var f_name: String = p1n if f_att == 1 else p2n
			var f_def_name: String = p2n if f_att == 1 else p1n
			var f_card: String = p1c if f_att == 1 else p2c
			var f_hits: int = int(ch["p1_hits"]) if f_att == 1 else int(ch["p2_hits"])
			var f_dmg: int = d1 if f_att == 1 else d2
			if f_dmg > 0:
				summary = "Relentless combination! %s unloaded %d hits of %s on %s for %d total damage (%s)." % [f_name, f_hits, f_card, f_def_name, f_dmg, mom_str]
				counterplay = "What Beat It: Multi-hit flurries stack fast when uncontested — a single Block cuts every hit's damage, or a cheap Dodge clears the per-hit SP cost."
			else:
				summary = "Weathering the storm! %s absorbed all %d hits of %s's %s on their guard without taking a scratch (%s)." % [f_def_name, f_hits, f_name, f_card, mom_str]
				counterplay = "What Beat It: Throwing Repeat into a raised guard bleeds SP for zero damage — mix in a Guard Break or Tiring strike first."
			accent = Color(0.95, 0.30, 0.58)
		"trade":
			summary = "Firefight in the pocket! %s (%s, -%d HP) and %s (%s, -%d HP) collided head-on (%s)." % [p1n, p1c, d2, p2n, p2c, d1, mom_str]
			counterplay = "What Beat It: In simultaneous neutral scrambles, a lower-cost Opener or defensive read steals clean initiative instead of trading HP."
			accent = Color(1.0, 0.72, 0.28)
		"block":
			var blocker_id: int = 2 if init_id == 1 else 1
			var blocker_name: String = p1n if blocker_id == 1 else p2n
			var att_name_b: String = p2n if blocker_id == 1 else p1n
			var blk_card: String = p1c if blocker_id == 1 else p2c
			var att_card_b: String = p2c if blocker_id == 1 else p1c
			summary = "Tight shell! %s raised %s and soaked %s's %s for zero damage while catching a breath (%s)." % [blocker_name, blk_card, att_name_b, att_card_b, mom_str]
			counterplay = "What Beat It: Predictable blocking invites Guard Break or Tiring pressure — %s can punish the shell next clash." % att_name_b
			accent = Color(0.60, 0.76, 0.92)
		"hit":
			var hitter_id: int = 1 if d1 > 0 else 2
			var hitter_name: String = p1n if hitter_id == 1 else p2n
			var target_name: String = p2n if hitter_id == 1 else p1n
			var h_card: String = p1c if hitter_id == 1 else p2c
			var t_card: String = p2c if hitter_id == 1 else p1c
			var h_dmg: int = d1 if hitter_id == 1 else d2
			if pre_mom == 0:
				summary = "Opening statement! %s beat %s (%s) off the line with %s for %d damage (%s)." % [hitter_name, target_name, t_card, h_card, h_dmg, mom_str]
				counterplay = "What Beat It: At Neutral, lower SP cost wins priority — %s needed a faster Opener or defensive read to avoid giving up first blood." % target_name
			else:
				summary = "Clean connection! %s drove %s straight past %s's %s for %d damage (%s)." % [hitter_name, h_card, target_name, t_card, h_dmg, mom_str]
				counterplay = "What Beat It: %s's %s couldn't cover that threat — adjust to Block, Dodge (≥ SP cost), or Parry to flip the exchange." % [target_name, t_card]
			accent = Color(0.0, 0.86, 0.98) if hitter_id == 1 else Color(0.95, 0.24, 0.48)
		_:
			summary = "Tactical reset. %s (%s) and %s (%s) jockeyed for spacing and cardio (%s)." % [p1n, p1c, p2n, p2c, mom_str]
			counterplay = "What Beat It: Neither side committed big damage — watch SP reserves and Opening caps heading into the next clash."
			accent = Color(0.72, 0.82, 0.94)

	return {
		"summary": summary,
		"counterplay": counterplay,
		"accent": accent,
	}
