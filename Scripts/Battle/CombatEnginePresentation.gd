extends RefCounted
class_name CombatEnginePresentation

const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")


static func push_outcome_banner_event(
	s: CombatSnapshotScript, winner_id: int, is_initial_clash: bool, initial_reason: String,
	pre_mom: int, post_mom: int, p1_card: ActionData, p2_card: ActionData,
	p1_active: bool, p2_active: bool, p1_parry: bool, p2_parry: bool,
	p1_dodged: bool, p2_dodged: bool, p1_rev: bool, p2_rev: bool,
	wall_crush_target: int, p1_res: Dictionary, p2_res: Dictionary,
	is_fatal: bool, events: Array[Dictionary], choreo: Dictionary = {}
) -> void:
	var p1_name: String = str(s.p1.get("character_name", "P1"))
	var p2_name: String = str(s.p2.get("character_name", "P2"))
	var mom_note: String = (" · Mom %d→%d" % [pre_mom, post_mom]) if (pre_mom != post_mom and pre_mom > 0) else ""
	var ko_tag: String = " — KO!" if is_fatal else ""

	var headline: String = ""
	var detail: String = ""
	var accent: Color = Color(0.85, 0.9, 1.0)

	if p1_active and p1_card.is_super:
		headline = "SUPER UNLEASHED!" + ko_tag
		detail = "%s fires %s (%d dmg)%s" % [p1_name, p1_card.display_name, int(p1_res.get("dmg_dealt", 0)), mom_note]
		accent = Color(1.0, 0.82, 0.25)
	elif p2_active and p2_card.is_super:
		headline = "SUPER UNLEASHED!" + ko_tag
		detail = "%s fires %s (%d dmg)%s" % [p2_name, p2_card.display_name, int(p2_res.get("dmg_dealt", 0)), mom_note]
		accent = Color(1.0, 0.45, 0.25)
	elif wall_crush_target != 0:
		var victim_name: String = p1_name if wall_crush_target == 1 else p2_name
		headline = "WALL CRUSH!" + ko_tag
		detail = "%s fell back at the Wall and took crush damage!" % victim_name
		accent = Color(1.0, 0.3, 0.3)
	elif p1_parry or p2_parry:
		var parrier: String = p1_name if p1_parry else p2_name
		headline = "PARRIED!" + ko_tag
		detail = "%s stole Momentum & negated the strike%s" % [parrier, mom_note]
		accent = Color(1.0, 0.88, 0.28)
	elif p1_rev or p2_rev:
		var reverser: String = p1_name if p1_rev else p2_name
		headline = "REVERSAL!" + ko_tag
		detail = "%s flipped Momentum and seized Offence%s" % [reverser, mom_note]
		accent = Color(0.35, 1.0, 0.85)
	elif p1_dodged or p2_dodged:
		var dodger: String = p2_name if p1_dodged else p1_name
		headline = "DODGED!" + ko_tag
		detail = "%s completely evaded the incoming attack%s" % [dodger, mom_note]
		accent = Color(0.45, 0.88, 1.0)
	elif bool(p1_res.get("guard_broken", false)) or bool(p2_res.get("guard_broken", false)):
		var breaker: String = p1_name if bool(p1_res.get("guard_broken", false)) else p2_name
		var dmg: int = int(p1_res.get("dmg_dealt", 0)) if bool(p1_res.get("guard_broken", false)) else int(p2_res.get("dmg_dealt", 0))
		headline = "GUARD BROKEN!" + ko_tag
		detail = "%s shattered Block for %d dmg%s" % [breaker, dmg, mom_note]
		accent = Color(1.0, 0.58, 0.18)
	elif int(p1_res.get("retaliated", 0)) > 0 or int(p2_res.get("retaliated", 0)) > 0:
		var reflected: int = maxi(int(p1_res.get("retaliated", 0)), int(p2_res.get("retaliated", 0)))
		var reflector: String = p2_name if int(p1_res.get("retaliated", 0)) > 0 else p1_name
		headline = "RETALIATED!" + ko_tag
		detail = "%s reflected %d damage back at the attacker!" % [reflector, reflected]
		accent = Color(1.0, 0.4, 0.88)
	elif is_initial_clash:
		var win_name: String = p1_name if winner_id == 1 else p2_name
		headline = "INITIAL CLASH · %s LEADS!" % win_name.to_upper()
		detail = "%s · Takes Offence" % initial_reason
		accent = Color(0.4, 0.92, 1.0) if winner_id == 1 else Color(1.0, 0.48, 0.45)
	elif (bool(p1_res.get("blocked", false)) or bool(p2_res.get("blocked", false))) and int(p1_res.get("dmg_dealt", 0)) == 0 and int(p2_res.get("dmg_dealt", 0)) == 0:
		headline = "BLOCKED!"
		detail = "Guard absorbed all incoming damage%s" % mom_note
		accent = Color(0.68, 0.78, 0.9)
	else:
		var p1_dmg: int = int(p1_res.get("dmg_dealt", 0))
		var p2_dmg: int = int(p2_res.get("dmg_dealt", 0))
		if p1_dmg > 0 and p2_dmg > 0:
			headline = "HEAVY TRADE!" + ko_tag
			detail = "%s -%d HP · %s -%d HP%s" % [p1_name, p2_dmg, p2_name, p1_dmg, mom_note]
			accent = Color(1.0, 0.72, 0.35)
		elif p1_dmg > 0:
			headline = ("CLEAN HIT! -%d HP" % p1_dmg) + ko_tag
			detail = "%s lands %s%s" % [p1_name, p1_card.display_name, mom_note]
			accent = Color(0.45, 0.9, 1.0)
		elif p2_dmg > 0:
			headline = ("CLEAN HIT! -%d HP" % p2_dmg) + ko_tag
			detail = "%s lands %s%s" % [p2_name, p2_card.display_name, mom_note]
			accent = Color(1.0, 0.48, 0.45)
		else:
			headline = "POSITIONING EXCHANGE"
			detail = "%s vs %s%s" % [p1_card.display_name, p2_card.display_name, mom_note]
			accent = Color(0.75, 0.82, 0.92)

	var tape_tags: Array[String] = []
	if p1_parry or p2_parry: tape_tags.append("PARRY")
	if p1_dodged or p2_dodged: tape_tags.append("DODGE")
	if p1_rev or p2_rev: tape_tags.append("REVERSAL")
	if bool(p1_res.get("guard_broken", false)) or bool(p2_res.get("guard_broken", false)): tape_tags.append("GUARD BREAK")
	if wall_crush_target != 0: tape_tags.append("WALL CRUSH")
	if (p1_card != null and p1_card.is_super) or (p2_card != null and p2_card.is_super): tape_tags.append("SUPER")
	if is_fatal: tape_tags.append("KO")
	for ev_t: Dictionary in events:
		if str(ev_t.get("type", "")) == "callout":
			var ct: String = str(ev_t.get("text", ""))
			if ct.begins_with("DISCHARGE!") and not ("DISCHARGE" in tape_tags):
				tape_tags.append("DISCHARGE")
			elif ct == "ASCENDED!" and not ("ASCENDED" in tape_tags):
				tape_tags.append("ASCENDED")
			elif ct == "AMBUSH!" and not ("AMBUSH" in tape_tags):
				tape_tags.append("AMBUSH")
			elif (ct == "SHADOW CLONE!" or ct == "CLONE STRIKE!" or ct == "SUBSTITUTION!") and not ("CLONE" in tape_tags):
				tape_tags.append("CLONE")

	events.append({
		"type": "outcome_banner",
		"headline": headline,
		"detail": detail,
		"accent": accent,
		"tape_entry": {
			"p1_card": p1_card.display_name if p1_card != null else "-",
			"p2_card": p2_card.display_name if p2_card != null else "-",
			"p1_hp": maxi(0, int(s.p1["current_hp"])),
			"p1_sp": maxi(0, int(s.p1["current_sp"])),
			"p2_hp": maxi(0, int(s.p2["current_hp"])),
			"p2_sp": maxi(0, int(s.p2["current_sp"])),
			"pre_mom": pre_mom,
			"post_mom": post_mom,
			"p1_dmg": int(p1_res.get("dmg_dealt", 0)),
			"p2_dmg": int(p2_res.get("dmg_dealt", 0)),
			"headline": headline,
			"tags": tape_tags,
			"winner_id": winner_id,
			"initiator_id": int(choreo.get("initiator_id", winner_id)),
			"outcome": str(choreo.get("outcome_kind", "positioning")),
			"p1_hits": int(choreo.get("p1_hits", 1)),
			"p2_hits": int(choreo.get("p2_hits", 1)),
			"p1_type": int(p1_card.type) if p1_card != null else 0,
			"p2_type": int(p2_card.type) if p2_card != null else 0,
			"p1_cost": p1_card.cost if p1_card != null else 0,
			"p2_cost": p2_card.cost if p2_card != null else 0,
			"p1_blocked": bool(p1_res.get("blocked", false)),
			"p2_blocked": bool(p2_res.get("blocked", false)),
			"p1_guard_broken": bool(p1_res.get("guard_broken", false)),
			"p2_guard_broken": bool(p2_res.get("guard_broken", false)),
			"p1_parry": p1_parry,
			"p2_parry": p2_parry,
			"p1_dodged": p1_dodged,
			"p2_dodged": p2_dodged,
			"p1_rev": p1_rev,
			"p2_rev": p2_rev,
			"wall_crush": wall_crush_target,
			"p1_retal": int(p1_res.get("retaliated", 0)),
			"p2_retal": int(p2_res.get("retaliated", 0)),
			"p1_feint": bool(p1_card != null and p1_card.feint),
			"p2_feint": bool(p2_card != null and p2_card.feint),
			"p1_super": bool(p1_card != null and p1_card.is_super),
			"p2_super": bool(p2_card != null and p2_card.is_super),
		},
	})


static func build_choreography_payload(
	winner_id: int, is_initial_clash: bool, pre_mom: int, post_mom: int,
	p1_card: ActionData, p2_card: ActionData,
	p1_active: bool, p2_active: bool, p1_hits: int, p2_hits: int,
	p1_parry: bool, p2_parry: bool, p1_dodged: bool, p2_dodged: bool,
	p1_rev: bool, p2_rev: bool, wall_crush_target: int,
	p1_res: Dictionary, p2_res: Dictionary, is_fatal: bool
) -> Dictionary:
	var p1_dmg: int = int(p1_res.get("dmg_dealt", 0))
	var p2_dmg: int = int(p2_res.get("dmg_dealt", 0))
	var p1_blocked: bool = bool(p1_res.get("blocked", false))
	var p2_blocked: bool = bool(p2_res.get("blocked", false))
	var p1_guard_broken: bool = bool(p1_res.get("guard_broken", false))
	var p2_guard_broken: bool = bool(p2_res.get("guard_broken", false))
	var p1_retaliated: int = int(p1_res.get("retaliated", 0))
	var p2_retaliated: int = int(p2_res.get("retaliated", 0))

	var p1_is_off: bool = (p1_card != null and p1_card.type == ActionData.Type.OFFENCE)
	var p2_is_off: bool = (p2_card != null and p2_card.type == ActionData.Type.OFFENCE)
	var initiator_id: int = winner_id
	if p1_is_off and not p2_is_off:
		initiator_id = 1
	elif p2_is_off and not p1_is_off:
		initiator_id = 2
	elif p1_is_off and p2_is_off and p1_dmg > 0 and p2_dmg > 0:
		initiator_id = 0
	elif not p1_is_off and not p2_is_off:
		initiator_id = 0

	var p1_flurry: bool = (p1_active and p1_hits >= 2 and p1_is_off)
	var p2_flurry: bool = (p2_active and p2_hits >= 2 and p2_is_off)
	var outcome_kind: String = "positioning"
	if wall_crush_target != 0:
		outcome_kind = "wall_crush"
	elif p1_parry or p2_parry:
		outcome_kind = "parry"
	elif p1_rev or p2_rev:
		outcome_kind = "reversal"
	elif p1_dodged or p2_dodged:
		outcome_kind = "dodge"
	elif p1_guard_broken or p2_guard_broken:
		outcome_kind = "guard_break"
	elif p1_flurry or p2_flurry:
		outcome_kind = "flurry"
	elif p1_dmg > 0 and p2_dmg > 0:
		outcome_kind = "trade"
	elif p1_dmg > 0 or p2_dmg > 0:
		outcome_kind = "hit"
	elif p1_blocked or p2_blocked:
		outcome_kind = "block"

	return {
		"winner_id": winner_id,
		"initiator_id": initiator_id,
		"is_initial_clash": is_initial_clash,
		"p1_active": p1_active,
		"p2_active": p2_active,
		"p1_hits": p1_hits,
		"p2_hits": p2_hits,
		"p1_dmg": p1_dmg,
		"p2_dmg": p2_dmg,
		"p1_blocked": p1_blocked,
		"p2_blocked": p2_blocked,
		"p1_guard_broken": p1_guard_broken,
		"p2_guard_broken": p2_guard_broken,
		"p1_parry": p1_parry,
		"p2_parry": p2_parry,
		"p1_dodged": p1_dodged,
		"p2_dodged": p2_dodged,
		"p1_reversal": p1_rev,
		"p2_reversal": p2_rev,
		"p1_retaliated": p1_retaliated,
		"p2_retaliated": p2_retaliated,
		"wall_crush_target": wall_crush_target,
		"pre_mom": pre_mom,
		"post_mom": post_mom,
		"p1_feint": bool(p1_card != null and p1_card.feint),
		"p2_feint": bool(p2_card != null and p2_card.feint),
		"fatal": is_fatal,
		"outcome_kind": outcome_kind,
	}
