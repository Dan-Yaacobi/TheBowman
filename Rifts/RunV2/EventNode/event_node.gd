class_name EventNode extends RunNodeWorld
## Hosts one existing event scene as a node (event and elite portals). The event is picked when
## the crossroads gate is rolled (RunNodeData.events) and handed over by GameManager. The
## event's own exit portal leads on (GameManager routes event_exit_requested to the next
## crossroads).

@onready var loot_manager: LootManager = $LootManager

## The event to play, set by GameManager before the node enters the tree.
var _event_scene: PackedScene = null
## Event test (debug hub portal): free falls, no run state.
var _is_test: bool = false


## Called by GameManager before the node enters the tree.
func setup_event(event_scene: PackedScene) -> void:
	_event_scene = event_scene


## Called by GameManager before the node enters the tree.
func setup_test(event_scene: PackedScene) -> void:
	_event_scene = event_scene
	_is_test = true
	counts_as_node = false
	counts_as_run = false


func extra_node_set_functions() -> void:
	# Event rewards and item blessings drop through the world's loot manager.
	loot_manager.set_up()
	if _event_scene == null:
		push_error("EventNode: no event handed over")
		return
	current_event = _event_scene.instantiate()
	add_child(current_event)
	if _is_test:
		for node: Node in current_event.find_children("*", "Area2D", true, false):
			if node is FallingDeath:
				(node as FallingDeath).costs_heart = false


func extra_node_exit_functions() -> void:
	loot_manager.unset_up()


func spawn_position() -> Vector2:
	if is_instance_valid(current_event):
		return current_event.get_event_spawn()
	return super.spawn_position()


func on_world_ready() -> void:
	if is_instance_valid(current_event):
		current_event.on_event_entered()
		EventBus.event_entered.emit()
