class_name GameWorld extends Node2D

@export var event_offset: Vector2 = Vector2(0.0, -50000.0)
## Sideways impulse between items dropped in the same frame (boss loot), so they land apart.
@export var drop_spread_impulse: float = 90.0

var effects: Array[Node2D] = []
var current_enemies: Array[Enemy] = []
var has_respawns: bool = false
## Where a fall puts the player back. While they last landed on an island (still solid),
## it's that island's respawn spot right now, so a moving island takes it along.
## Setting a position directly forgets the island.
var respawn_position: Vector2:
	get:
		if is_instance_valid(_respawn_island) and _respawn_island.is_solid():
			return _respawn_island.get_respawn_position()
		return _respawn_position
	set(value):
		_respawn_position = value
		_respawn_island = null
var _respawn_position: Vector2
var _respawn_island: Island = null
var current_event: Event = null
var suspended_enemies: Array[Enemy] = []
var _event_return_position: Vector2 = Vector2.ZERO
## Where the player is sent when they die in this world.
var death_world: GameWorlds.worlds = GameWorlds.worlds.Main_Menu
## False for practice worlds (the tutorial): dying there doesn't save or show the run summary.
var counts_as_run: bool = true
## New drops of this frame, fanned out around the drop point.
var _fresh_drops: Array[Equipment] = []

func set_world() -> void:
	EventBus.enemy_summoned.connect(add_enemy)
	EventBus.enemy_died.connect(remove_enemy)
	EventBus.summon_effect.connect(summon_effect)
	EventBus.equipment_dropped.connect(drop_equipment)
	EventBus.world_ready.connect(_on_world_ready, CONNECT_ONE_SHOT)
	EventBus.rift_respawn_position.connect(set_respawn_pos)
	EventBus.rift_respawn_island.connect(set_respawn_island)
	EventBus.respawn_player.connect(respawn)

	extra_set_world_functions()

func exit_world() -> void:
	if is_instance_valid(current_event):
			current_event.on_event_exited()
	EventBus.enemy_summoned.disconnect(add_enemy)
	EventBus.enemy_died.disconnect(remove_enemy)
	EventBus.summon_effect.disconnect(summon_effect)
	EventBus.equipment_dropped.disconnect(drop_equipment)
	EventBus.respawn_player.disconnect(respawn)
	EventBus.rift_respawn_position.disconnect(set_respawn_pos)
	EventBus.rift_respawn_island.disconnect(set_respawn_island)
	
	remove_effects()
	_clear_event()
	extra_exit_world_functions() 

func extra_set_world_functions() -> void:
	pass
	
func extra_exit_world_functions() -> void:
	pass
	
func _on_world_ready() -> void:
	pass

func on_world_ready() -> void:
	pass
	
func spawn_position() -> Vector2:
	return Vector2.ZERO

func summon_effect(effect: Node2D) -> void:
	effects.append(effect)
	if effect.get_parent():
		effect.reparent(self)
	else:
		call_deferred("add_child", effect)

		
func remove_effects() -> void:
	for effect in effects.duplicate():
		if is_instance_valid(effect):
			effect.queue_free()
	effects.clear()
			
func remove_effect(effect: Node2D) -> void:
	effects.erase(effect)

func add_enemy(_enemy: Enemy) -> void:
	if _enemy:
		current_enemies.append(_enemy)
		if _enemy.get_parent():
			_enemy.call_deferred("reparent", self)
		else:
			call_deferred("add_child",_enemy)

func remove_enemy(_enemy: Enemy) -> void:
	current_enemies.erase(_enemy)
	
func kill_all_enemies() -> void:
	# Untyped loop variable: the list can hold enemies that were already freed, and assigning
	# a freed instance to a typed (Enemy) variable crashes before is_instance_valid runs.
	for enemy in current_enemies.duplicate():
		if is_instance_valid(enemy):
			enemy.queue_free()
	current_enemies.clear()

func despawn_equipments() -> void:
	for child in get_children():
		if child is Equipment:
			child.clear_item(child)

## Returns the dropped node (new or existing).
func drop_equipment(equip_data: EquipmentData, _position: Vector2, _existing_equip: Equipment = null) -> Equipment:
	var new_equip: Equipment
	if _existing_equip:
		new_equip = _existing_equip
	else:
		new_equip = equip_data.equipment_scene.instantiate()
		new_equip.data = equip_data
		_fan_out_drop(new_equip)

	new_equip.global_position = _position
	if not new_equip.get_parent():
		call_deferred("add_child",new_equip)
	else:
		new_equip.call_deferred("reparent", self)
	return new_equip
## Spreads every item dropped this frame evenly around the drop point (left to right).
func _fan_out_drop(equip: Equipment) -> void:
	if _fresh_drops.is_empty():
		_clear_fresh_drops.call_deferred()
	_fresh_drops.append(equip)
	var count: int = _fresh_drops.size()
	if count < 2:
		return
	for i: int in count:
		_fresh_drops[i].drop_spread = (i - (count - 1) / 2.0) * drop_spread_impulse

func _clear_fresh_drops() -> void:
	_fresh_drops.clear()

func enter_event(event_scene: PackedScene, return_position: Vector2) -> Vector2:
	_event_return_position = return_position
	_suspend_world()
	extra_enter_event_functions()
	current_event = event_scene.instantiate()
	current_event.position = event_offset
	add_child(current_event)
	return current_event.get_event_spawn()

func exit_event() -> Vector2:
	current_event.on_event_exited()
	kill_all_enemies()
	remove_effects()
	_clear_event()
	_resume_world()
	extra_exit_event_functions()
	return _event_return_position

func extra_enter_event_functions() -> void:
	pass

func extra_exit_event_functions() -> void:
	pass

func _suspend_world() -> void:
	remove_effects()
	for enemy in current_enemies:
		if is_instance_valid(enemy):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			enemy.hide()
			suspended_enemies.append(enemy)
	current_enemies.clear()

func _resume_world() -> void:
	for enemy in suspended_enemies:
		if is_instance_valid(enemy):
			enemy.process_mode = Node.PROCESS_MODE_INHERIT
			enemy.show()
			current_enemies.append(enemy)
	suspended_enemies.clear()

func _clear_event() -> void:
	if is_instance_valid(current_event):
		current_event.queue_free()
	current_event = null

func set_respawn_pos(_position: Vector2) -> void:
	respawn_position = _position

## Respawns follow this island while it stays solid.
func set_respawn_island(island: Island) -> void:
	_respawn_island = island
	_respawn_position = island.get_respawn_position()

func get_respawn_island() -> Island:
	return _respawn_island if is_instance_valid(_respawn_island) else null
	
func respawn() -> void:
	EventBus.relocate_player.emit(respawn_position)
	PlayerManager.player.start_invincibilty()
	# After the relocate has placed the archer.
	get_tree().create_timer(0.15, false).timeout.connect(_show_respawn_effect)

func _show_respawn_effect() -> void:
	if is_inside_tree() and is_instance_valid(PlayerManager.player):
		EffectSprite.attach_over_player(&"player_respawn")
