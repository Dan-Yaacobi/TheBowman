class_name GatePlan extends Resource
## One crossroads of an act: how many portals it has and what can show up in them.
## All values are first-guess placeholders.

## Chance the gate has 3 portals instead of 2.
@export_range(0.0, 1.0) var three_portal_chance: float = 0.5
## Nodes the remaining portals are rolled from, by weight.
@export var weights: Dictionary[RunNodeData, float] = {}
## Always in the gate, whatever the rules say (e.g. the cleric before the boss).
@export var guaranteed: Array[RunNodeData] = []
## Every portal is combat.
@export var forced_combat: bool = false
## At least one portal is combat (when a combat node is in weights).
@export var require_combat: bool = true
## The gate can roll GateRules' surprise forced-combat chance.
@export var can_roll_forced_combat: bool = true
