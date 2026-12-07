extends AIBalanced
class_name AIAdaptive
## Adaptive Nemesis AI: tracks opponent habits mid-match (Block spam, Heavy spam, Light/Flurry spam)
## and dynamically shifts its Guard Break, Parry, Dodge, and Retaliate scoring weights.

static var _habits: Dictionary = {
	1: { "block": 0, "heavy": 0, "light": 0, "parry": 0 },
	2: { "block": 0, "heavy": 0, "light": 0, "parry": 0 },
}


static func reset_habits() -> void:
	_habits = {
		1: { "block": 0, "heavy": 0, "light": 0, "parry": 0 },
		2: { "block": 0, "heavy": 0, "light": 0, "parry": 0 },
	}


static func record_opponent_card(player_id: int, card: ActionData) -> void:
	if card == null or card.is_struggle:
		return
	if not _habits.has(player_id):
		_habits[player_id] = { "block": 0, "heavy": 0, "light": 0, "parry": 0 }
	var h: Dictionary = _habits[player_id] as Dictionary
	if card.block_value >= 2 and card.damage == 0:
		h["block"] = int(h.get("block", 0)) + 1
	if card.is_parry:
		h["parry"] = int(h.get("parry", 0)) + 1
	if card.type == ActionData.Type.OFFENCE and (card.cost >= 2 or card.damage >= 3):
		h["heavy"] = int(h.get("heavy", 0)) + 1
	elif card.type == ActionData.Type.OFFENCE and card.cost <= 1:
		h["light"] = int(h.get("light", 0)) + 1


static func get_habits_for(player_id: int) -> Dictionary:
	return (_habits.get(player_id, {}) as Dictionary).duplicate()


func score_action(card: ActionData, me: CharacterData, opp: CharacterData, my_id: int) -> float:
	var base: float = super.score_action(card, me, opp, my_id)
	if card == null or card.is_struggle:
		return base
	var opp_id: int = 2 if my_id == 1 else 1
	var h: Dictionary = _habits.get(opp_id, {}) as Dictionary
	var blk_cnt: int = int(h.get("block", 0))
	var hvy_cnt: int = int(h.get("heavy", 0))
	var lgt_cnt: int = int(h.get("light", 0))
	var pry_cnt: int = int(h.get("parry", 0))

	if blk_cnt >= 2 and card.guard_break:
		base += minf(36.0, float(blk_cnt) * 8.5)
	if hvy_cnt >= 2 and (card.is_parry or card.dodge_value > 0):
		base += minf(34.0, float(hvy_cnt) * 8.0)
	if lgt_cnt >= 2 and (card.block_value >= 2 or card.retaliate):
		base += minf(28.0, float(lgt_cnt) * 7.0)
	if pry_cnt >= 2 and (card.guard_break or (card.type == ActionData.Type.OFFENCE and card.cost <= 1)):
		base += minf(24.0, float(pry_cnt) * 6.0)
	return base
