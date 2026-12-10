extends AIBalanced
class_name AIAdaptive
## Adaptive Nemesis AI: tracks opponent habits over a rolling window (Block, Heavy, Light, Parry,
## Dodge, Guard Break) and dynamically shifts counter-play weights and lookahead expectations.

const HABIT_WINDOW: int = 8

static var _history: Dictionary = {
	1: [],
	2: [],
}


static func reset_habits() -> void:
	_history = {
		1: [],
		2: [],
	}


static func _extract_tags(card: ActionData) -> Array[String]:
	var tags: Array[String] = []
	if card == null or card.is_struggle:
		return tags
	if card.block_value >= 2 and card.damage == 0:
		tags.append("block")
	if card.is_parry:
		tags.append("parry")
	if card.dodge_value > 0:
		tags.append("dodge")
	if card.guard_break:
		tags.append("guard_break")
	if card.type == ActionData.Type.OFFENCE and (card.cost >= 2 or card.damage >= 3):
		tags.append("heavy")
	elif card.type == ActionData.Type.OFFENCE and card.cost <= 1:
		tags.append("light")
	return tags


static func record_opponent_card(player_id: int, card: ActionData) -> void:
	if card == null or card.is_struggle:
		return
	if not _history.has(player_id):
		_history[player_id] = []
	var arr: Array = _history[player_id] as Array
	arr.append({ "tags": _extract_tags(card) })
	while arr.size() > HABIT_WINDOW:
		arr.pop_front()


static func get_habits_for(player_id: int) -> Dictionary:
	var counts: Dictionary = {
		"block": 0,
		"heavy": 0,
		"light": 0,
		"parry": 0,
		"dodge": 0,
		"guard_break": 0,
		"total": 0,
	}
	var arr: Array = _history.get(player_id, []) as Array
	counts["total"] = arr.size()
	for entry: Variant in arr:
		if not (entry is Dictionary):
			continue
		var tags: Array = (entry as Dictionary).get("tags", []) as Array
		for t: Variant in tags:
			var k: String = str(t)
			if counts.has(k):
				counts[k] = int(counts[k]) + 1
	return counts


## Returns a likelihood multiplier in [0.6, 2.4] for how often [param player_id] plays cards matching [param card]'s archetype.
static func get_card_habit_weight(player_id: int, card: ActionData) -> float:
	if card == null or card.is_struggle:
		return 1.0
	var h: Dictionary = get_habits_for(player_id)
	var total: int = int(h.get("total", 0))
	if total < 2:
		return 1.0
	var tags: Array[String] = _extract_tags(card)
	if tags.is_empty():
		return 1.0
	var max_rate: float = 0.0
	for t: String in tags:
		var rate: float = float(int(h.get(t, 0))) / float(total)
		max_rate = maxf(max_rate, rate)
	return clampf(0.6 + max_rate * 2.2, 0.6, 2.4)


func _score_archetype_bonus(card: ActionData, me: CharacterData, opp: CharacterData, my_id: int, ctx: Dictionary) -> float:
	var base: float = super._score_archetype_bonus(card, me, opp, my_id, ctx)
	if card == null or card.is_struggle:
		return base
	var opp_id: int = 2 if my_id == 1 else 1
	var h: Dictionary = get_habits_for(opp_id)
	var blk_cnt: int = int(h.get("block", 0))
	var hvy_cnt: int = int(h.get("heavy", 0))
	var lgt_cnt: int = int(h.get("light", 0))
	var pry_cnt: int = int(h.get("parry", 0))
	var ddg_cnt: int = int(h.get("dodge", 0))

	if blk_cnt >= 2 and card.guard_break:
		base += minf(36.0, float(blk_cnt) * 8.5)
	if hvy_cnt >= 2 and (card.is_parry or card.dodge_value > 0):
		base += minf(34.0, float(hvy_cnt) * 8.0)
	if lgt_cnt >= 2 and (card.block_value >= 2 or card.retaliate):
		base += minf(28.0, float(lgt_cnt) * 7.0)
	if pry_cnt >= 2 and (card.guard_break or (card.type == ActionData.Type.OFFENCE and card.cost <= 1)):
		base += minf(24.0, float(pry_cnt) * 6.0)
	if ddg_cnt >= 2 and (card.guard_break or card.tiring > 0 or (card.type == ActionData.Type.OFFENCE and card.cost <= 1)):
		base += minf(22.0, float(ddg_cnt) * 5.5)
	return base
