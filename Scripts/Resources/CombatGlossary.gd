extends RefCounted
class_name CombatGlossary

const KEYWORD_DEFS: Dictionary = {
	"Ambush": "If you have a Shadow Clone, gain Guard Break.",
	"Block": "Reduce incoming damage by X",
	"Charge": "Gain X Ki (max 3). Ki persists between clashes until Discharged.",
	"Cost": "Lose X stamina",
	"Counter": "You must have used an action with Create Opening in the previous clash",
	"Create Opening": "Your opponent's next action cannot have a Cost trait higher than X",
	"Damage": "Reduce your opponent's health by X",
	"Defence": "Can only be used on the defensive. Gains the Recover 1 trait if this action deals no Damage.",
	"Discharge": "Spend all current Ki to empower the listed stat (+1 per Ki spent). Still playable at 0 Ki at base stats.",
	"Dodge": "You ignore the effects of your opponent's action if its total stamina cost is X or below",
	"Fall Back": "Lose X momentum",
	"Guard Break": "Ignore the 'Block X' trait of your opponent's action",
	"Heal": "Gain X HP",
	"Injure": "Your opponent loses 1 HP at the end of every subsequent clash until they use an action with Heal X or Fall Back X, or the combat ends",
	"Momentum": "Gain X momentum",
	"Multi": "Locks your opponent into repeating their same action next clash for free (0 SP) while capping your next action to Cost X or below. Cannot be chained from another Multi action.",
	"Offence": "Can only be used on the offensive. If you are reduced to 0 SP, your combo ends",
	"Opener": "Only actions with this trait can be used to start a combo",
	"Opportunity": "Increase your next action's momentum by X, and reduce its stamina cost by X",
	"Parry": "Your action steals the total Momentum gained by your opponent's action (including all Repeat hits and Opportunity). If this causes the momentum tracker to move in your direction (stolen total Momentum > your Fall Back), your opponent's action has no effect on you, and your opponent's next action must have the Opener trait",
	"Recover": "Gain X stamina",
	"Repeat": "Executes up to X times in one clash, paying SP for each hit while affordable. Block applies per hit; Opportunity applies to the first hit only.",
	"Retaliate": "Your opponent takes the same incoming damage as their attack (before your Block or Shadow Clone), reduced by their Block or Dodge",
	"Reversal": "If the momentum tracker moves closer to your side from this clash, the current combo ends and you take the offence, even if you do not have the momentum advantage. This applies even in the initial clash",
	"Smoke": "Create a Shadow Clone (max 1). Shadow Clones absorb 1 incoming damage, then vanish.",
	"Super": "Unlocks for the rest of combat once the momentum tracker reaches the far end of your side (slot 1 for P1, slot 8 for P2). Can only be used once per combat",
	"Tiring": "Cause the opponent to lose X Stamina (drains HP from Heavy fighters if they are out of SP)",
	"Trap": "Places a 1-clash Trap on your opponent (max 1). If their next action matches the condition, they take 1 unblockable damage."
}
