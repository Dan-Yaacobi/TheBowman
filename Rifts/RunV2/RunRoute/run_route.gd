class_name RunRoute extends RefCounted
## Progress through one Run Structure v2 run: acts (one per biome), each a chain of nodes the
## player picks at crossroads, ending in the biome's wizard. Owned by GameManager for one run.

var nodes_per_act: int = 5
## 0 = dirt, 1 = snow, 2 = hell. Reaching BIOME_COUNT means every act is done.
var act_index: int = 0
## Nodes finished in the current act.
var nodes_done_in_act: int = 0
## The node being played; null while at a crossroads or in a boss arena.
var current_node: RunNodeData = null
## Every node entered this run, in order.
var history: Array[RunNodeData] = []
## The portals of the crossroads being visited. Rolled once per visit, so a reload shows the same gate.
var current_gate: Array[RunNodeData] = []
## The content (layout, event) behind each portal of current_gate, same order.
var current_gate_content: Array[PackedScene] = []
## Gates rolled this run.
var gates_rolled: int = 0
## Layouts and events played this act; no-repeat nodes don't offer them again until next act.
var used_content: Array[PackedScene] = []
## Surprise forced-combat gates rolled this act.
var forced_rolled_in_act: int = 0


func _init(_nodes_per_act: int) -> void:
	nodes_per_act = maxi(_nodes_per_act, 1)


func enter_node(node: RunNodeData, content: PackedScene) -> void:
	current_node = node
	history.append(node)
	if content and node.has_content_pool():
		used_content.append(content)
	current_gate.clear()
	current_gate_content.clear()


func complete_node() -> void:
	current_node = null
	nodes_done_in_act += 1


func is_act_finished() -> bool:
	return nodes_done_in_act >= nodes_per_act


func nodes_left_in_act() -> int:
	return maxi(nodes_per_act - nodes_done_in_act, 0)


## The wizard died: next biome, fresh act.
func finish_act() -> void:
	act_index += 1
	nodes_done_in_act = 0
	current_node = null
	current_gate.clear()
	current_gate_content.clear()
	used_content.clear()
	forced_rolled_in_act = 0


func is_run_finished() -> bool:
	return act_index >= CustomVariables.BIOME_COUNT


func get_biome() -> Rift.Type:
	return clampi(act_index, 0, Rift.Type.size() - 1) as Rift.Type


## The nodes finished in the current act, in order.
func act_history() -> Array[RunNodeData]:
	var start: int = maxi(history.size() - nodes_done_in_act - (1 if current_node else 0), 0)
	return history.slice(start)


## Non-combat nodes (events, rests) taken in a row this act, most recent first.
func non_combat_streak() -> int:
	var streak: int = 0
	var taken: Array[RunNodeData] = act_history()
	for i: int in range(taken.size() - 1, -1, -1):
		var type: RunNodeData.Type = taken[i].type
		if type == RunNodeData.Type.COMBAT or type == RunNodeData.Type.ELITE:
			break
		streak += 1
	return streak


## The procedural-rift rift_level matching the next (or current) node, so systems that read
## stats.rift_level (loot, enemy entries, events, island looks, portal looks) keep working.
## The act's nodes spread evenly over the biome's RIFTS_PER_TYPE levels.
func get_equivalent_rift_level() -> int:
	var per_biome: int = CustomVariables.RIFTS_PER_TYPE
	var node_index: int = mini(nodes_done_in_act, nodes_per_act - 1)
	@warning_ignore("integer_division")
	var step: int = mini(node_index * per_biome / nodes_per_act, per_biome - 1)
	return mini(act_index, CustomVariables.BIOME_COUNT - 1) * per_biome + 1 + step


# --- Save ---

func to_save() -> Dictionary:
	return {
		"nodes_per_act": nodes_per_act,
		"act": act_index,
		"done": nodes_done_in_act,
		"history": _paths(history),
		"gate": _paths(current_gate),
		"gate_content": _scene_paths(current_gate_content),
		"gates_rolled": gates_rolled,
		"used_content": _scene_paths(used_content),
		"forced_rolled": forced_rolled_in_act,
	}

## Null if the data is empty. Nodes or events that no longer exist are skipped.
static func from_save(data: Dictionary) -> RunRoute:
	if data.is_empty():
		return null
	var route: RunRoute = RunRoute.new(int(data.get("nodes_per_act", 5)))
	route.act_index = int(data.get("act", 0))
	route.nodes_done_in_act = int(data.get("done", 0))
	route.gates_rolled = int(data.get("gates_rolled", 0))
	route.history = _load_nodes(data.get("history", []))
	route.forced_rolled_in_act = int(data.get("forced_rolled", 0))
	route.used_content = _load_scenes(data.get("used_content", []))
	var gate: Array[RunNodeData] = _load_nodes(data.get("gate", []))
	var content: Array[PackedScene] = _load_scenes(data.get("gate_content", []))
	# A gate whose nodes or content changed since the save is rolled again.
	if _is_gate_intact(gate, content, (data.get("gate", []) as Array).size()):
		route.current_gate = gate
		route.current_gate_content = content
	return route

static func _paths(nodes: Array[RunNodeData]) -> Array:
	var out: Array = []
	for node: RunNodeData in nodes:
		if node and node.resource_path != "":
			out.append(node.resource_path)
	return out

static func _is_gate_intact(gate: Array[RunNodeData], content: Array[PackedScene], saved_size: int) -> bool:
	if gate.size() != saved_size or content.size() != saved_size:
		return false
	for i: int in gate.size():
		if gate[i].has_content_pool() and content[i] == null:
			return false
	return true

## Empty strings keep the slot of portals without content.
static func _scene_paths(scenes: Array[PackedScene]) -> Array:
	var out: Array = []
	for scene: PackedScene in scenes:
		out.append(scene.resource_path if scene else "")
	return out

## Unknown paths load as null, so slots stay aligned with the gate.
static func _load_scenes(paths: Array) -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for raw: Variant in paths:
		var path: String = str(raw)
		out.append(load(path) as PackedScene if path != "" and ResourceLoader.exists(path) else null)
	return out

static func _load_nodes(paths: Array) -> Array[RunNodeData]:
	var out: Array[RunNodeData] = []
	for raw: Variant in paths:
		var path: String = str(raw)
		if ResourceLoader.exists(path):
			var node: RunNodeData = load(path) as RunNodeData
			if node:
				out.append(node)
	return out
