class_name GateRules extends Resource
## Rolls the portals of one crossroads. The act's rhythm (which nodes each crossroads can offer,
## by weight) comes from an ActPlan; the rules below react to what the player actually took.
## Each portal's content (layout, event) is picked here too and stored on the route.
## All values are first-guess placeholders.

## One plan per biome (dirt, snow, hell). Biomes past the end use the last plan.
@export var act_plans: Array[ActPlan] = []

@export_group("Rules")
## Chance a gate allowing it turns all combat. At most max_rolled_forced_per_act per act.
@export_range(0.0, 1.0) var forced_combat_chance: float = 0.12
@export var max_rolled_forced_per_act: int = 1
## After this many events/rests in a row, the next gate is all combat (elites count as combat).
@export var max_non_combat_streak: int = 2
@export var max_elites_per_gate: int = 1
## No elite portal right after an elite.
@export var no_elite_after_elite: bool = true
## No rest portal right after resting (guaranteed rests still show).
@export var no_rest_after_rest: bool = true


func roll_gate(route: RunRoute, rng: RandomNumberGenerator) -> void:
	route.current_gate.clear()
	route.current_gate_content.clear()
	var biome: int = route.get_biome()
	var act_plan: ActPlan = _get_act_plan(biome)
	var plan: GatePlan = act_plan.get_gate(route.nodes_done_in_act, route.nodes_left_in_act()) if act_plan else null
	if plan == null:
		push_error("GateRules: no act plan for biome %d" % biome)
		return
	# The level of the node these portals lead to (events gate on it).
	var level: int = route.get_equivalent_rift_level()
	var taken: Array[RunNodeData] = route.act_history()
	var weights: Dictionary[RunNodeData, float] = _allowed_weights(plan, taken, biome)
	var combat: RunNodeData = _find_combat(weights)
	var count: int = 3 if rng.randf() < plan.three_portal_chance else 2

	var forced: bool = combat != null and (plan.forced_combat
		or route.non_combat_streak() >= max_non_combat_streak
		or (plan.can_roll_forced_combat and route.forced_rolled_in_act < max_rolled_forced_per_act
			and rng.randf() < forced_combat_chance))
	if forced:
		if not plan.forced_combat and route.non_combat_streak() < max_non_combat_streak:
			route.forced_rolled_in_act += 1
		for i: int in count:
			_add_portal(route, combat, level, rng)
		if not route.current_gate.is_empty():
			route.gates_rolled += 1
			return

	for node: RunNodeData in plan.guaranteed:
		if node and node.appears_in(biome):
			_add_portal(route, node, level, rng)
	if plan.require_combat and combat != null and not route.current_gate.has(combat):
		_add_portal(route, combat, level, rng)
	while route.current_gate.size() < count:
		var node: RunNodeData = _roll_node(route.current_gate, weights, route, level, rng)
		if node == null:
			break
		_add_portal(route, node, level, rng)
	if route.current_gate.is_empty():
		_add_fallback_portal(route, plan, level, rng)
	_shuffle_gate(route, rng)
	route.gates_rolled += 1


func _get_act_plan(biome: int) -> ActPlan:
	if act_plans.is_empty():
		return null
	return act_plans[mini(biome, act_plans.size() - 1)]


## The plan's weights minus nodes the act's history rules out.
func _allowed_weights(plan: GatePlan, taken: Array[RunNodeData], biome: int) -> Dictionary[RunNodeData, float]:
	var last: RunNodeData = taken.back() if not taken.is_empty() else null
	var allowed: Dictionary[RunNodeData, float] = {}
	for node: RunNodeData in plan.weights:
		var weight: float = plan.weights[node]
		if node == null or weight <= 0.0 or not node.appears_in(biome):
			continue
		if node.max_per_act >= 0 and taken.count(node) >= node.max_per_act:
			continue
		if last and node.type == RunNodeData.Type.ELITE and last.type == RunNodeData.Type.ELITE and no_elite_after_elite:
			continue
		if last and node.type == RunNodeData.Type.REST and last.type == RunNodeData.Type.REST and no_rest_after_rest:
			continue
		allowed[node] = weight
	return allowed


func _find_combat(weights: Dictionary[RunNodeData, float]) -> RunNodeData:
	for node: RunNodeData in weights:
		if node.type == RunNodeData.Type.COMBAT:
			return node
	return null


## A weighted node not already in the gate that still has content to give; null if none.
func _roll_node(gate: Array[RunNodeData], weights: Dictionary[RunNodeData, float],
		route: RunRoute, level: int, rng: RandomNumberGenerator) -> RunNodeData:
	var elites: int = 0
	for node: RunNodeData in gate:
		if node.type == RunNodeData.Type.ELITE:
			elites += 1
	var options: Array[RunNodeData] = []
	var option_weights: PackedFloat32Array = PackedFloat32Array()
	for node: RunNodeData in weights:
		if gate.has(node):
			continue
		if node.type == RunNodeData.Type.ELITE and elites >= max_elites_per_gate:
			continue
		if node.pick_content(_excluded(route, node), level, rng) == null:
			continue
		options.append(node)
		option_weights.append(weights[node])
	if options.is_empty():
		return null
	return options[rng.rand_weighted(option_weights)]


## The rules ruled everything out: any planned node, repeats allowed, so the player is never
## stuck at an empty crossroads.
func _add_fallback_portal(route: RunRoute, plan: GatePlan, level: int, rng: RandomNumberGenerator) -> void:
	push_warning("GateRules: the rules left gate %d empty; ignoring them" % route.gates_rolled)
	for node: RunNodeData in plan.weights:
		if node:
			_add_portal(route, node, level, rng, true)
		if not route.current_gate.is_empty():
			return


## Adds a portal with freshly picked content, unless the node has nothing left to give.
func _add_portal(route: RunRoute, node: RunNodeData, level: int, rng: RandomNumberGenerator,
		allow_repeats: bool = false) -> void:
	var excluded: Array[PackedScene] = []
	if not allow_repeats:
		excluded = _excluded(route, node)
	var content: PackedScene = node.pick_content(excluded, level, rng)
	if content == null and node.has_content_pool():
		return
	route.current_gate.append(node)
	route.current_gate_content.append(content)


## Content the node can't pick: already played this act (no repeats) or already in this gate.
func _excluded(route: RunRoute, node: RunNodeData) -> Array[PackedScene]:
	var excluded: Array[PackedScene] = []
	if node.no_repeats:
		excluded.append_array(route.used_content)
	for i: int in route.current_gate.size():
		if route.current_gate[i] == node and route.current_gate_content[i]:
			excluded.append(route.current_gate_content[i])
	return excluded


func _shuffle_gate(route: RunRoute, rng: RandomNumberGenerator) -> void:
	for i: int in range(route.current_gate.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var node: RunNodeData = route.current_gate[i]
		route.current_gate[i] = route.current_gate[j]
		route.current_gate[j] = node
		var content: PackedScene = route.current_gate_content[i]
		route.current_gate_content[i] = route.current_gate_content[j]
		route.current_gate_content[j] = content
