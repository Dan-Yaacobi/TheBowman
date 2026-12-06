class_name ActPlan extends Resource
## The rhythm of one act: one GatePlan per crossroads, in order. The last one is always used
## for the crossroads before the boss.

@export var gates: Array[GatePlan] = []


## The plan for the crossroads with nodes_done nodes behind it and nodes_left ahead.
func get_gate(nodes_done: int, nodes_left: int) -> GatePlan:
	if gates.is_empty():
		return null
	if nodes_left <= 1:
		return gates[gates.size() - 1]
	return gates[mini(nodes_done, gates.size() - 1)]
