class_name CombatRift extends RunNodeWorld
## Base for hand-made combat layouts: make a layout with New Inherited Scene from
## CombatRiftBase.tscn, add islands, SpawnMarkers (anywhere in the scene), the chest, the
## scroll pedestal and an exit portal (Portal.tscn with Is Rift Portal on, usually a child of
## the exit island so it rides it), then assign it to Exit Portal. Before the player arrives an encounter set is rolled and placed on the
## markers, where its enemies wait; the exit stays locked until they're all dead.
## Instead of placing the exit, chest and pedestal by hand, drop PoiSlots (anywhere in the
## scene): the exit POI goes on a random slot, then the extra POIs fill the rest.

signal rift_cleared

## The layout's own exit (Portal.tscn, Is Rift Portal on). Locked until the fight is cleared.
## Leave empty when the layout uses PoiSlots: it's set to the exit POI's portal.
@export var exit_portal: Portal
## Placed first on a random PoiSlot, so even a single slot gets the exit. Must hold a Portal.
@export var exit_poi: PackedScene
## Fill the slots the exit didn't take, in this order: with more POIs than slots, the last
## ones are left out. Slots left over stay empty.
@export var extra_pois: Array[PackedScene] = []
@export_range(0,100,1,"suffix:%") var kills_required: float

@export_group("Artifact Portal")
## Chance this rift holds a bonus portal to a lore artifact event. It goes on a free island and
## opens once the fight is cleared.
@export_range(0.0, 1.0) var artifact_chance: float = 0.2
@export var artifact_catalog: ArtifactCatalog
## EventPortal.tscn
@export var artifact_portal_scene: PackedScene
@export_group("")

## Where the "enemies left" counter sits, relative to the exit portal's position.
@export var exit_counter_offset: Vector2 = Vector2(0, -48)
@onready var loot_manager: LootManager = $LootManager
@onready var encounter_director: EncounterDirector = $EncounterDirector

var is_cleared: bool = false
var _exit_counter: ExitLockCounter
var _artifact_portal: EventPortal = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Layout test (debug hub portal): no run state, free falls, a chosen or empty encounter.
var _test_mode: bool = false
var _test_encounter: EncounterSet = null
var _test_empty: bool = false


## Called by GameManager before the layout enters the tree.
func setup_test(encounter: EncounterSet, empty: bool) -> void:
	_test_mode = true
	_test_encounter = encounter
	_test_empty = empty
	# Not a run: no tracker record or blessing use, and dying doesn't save or show the summary.
	counts_as_node = false
	counts_as_run = false


func extra_node_set_functions() -> void:
	loot_manager.set_up()
	if _test_mode:
		($FallingDeath as FallingDeath).costs_heart = false
		add_child(LayoutTestSpawnPanel.new())
	_place_pois()
	if not _test_mode:
		_place_artifact_portal()
	if exit_portal == null:
		push_error("%s: assign Exit Portal in the inspector" % name)
	else:
		exit_portal.set_locked(true)
		# A sibling of the portal, so it rides the same island.
		_exit_counter = ExitLockCounter.new()
		_exit_counter.position = exit_portal.position + exit_counter_offset
		exit_portal.get_parent().add_child.call_deferred(_exit_counter)
		encounter_director.alive_count_changed.connect(_on_encounter_director_alive_count_changed)
	# Deferred: the previous world is still connected to enemy_summoned until it exits later
	# this frame, and would claim the enemies. Still placed before the fade-in.
	_place_encounter.call_deferred()


func extra_node_exit_functions() -> void:
	loot_manager.unset_up()


## Shuffles the slots, puts the exit POI on the first one and the extra POIs on the rest.
func _place_pois() -> void:
	var slots: Array[PoiSlot] = _find_poi_slots(self)
	if slots.is_empty():
		return
	if exit_poi == null:
		push_error("%s: has PoiSlots but no Exit Poi" % name)
		return
	if exit_portal != null:
		push_warning("%s: Exit Portal is set and the layout has PoiSlots; using the exit POI's portal" % name)
	slots.shuffle()
	var exit_instance: Node = exit_poi.instantiate()
	slots[0].add_child(exit_instance)
	exit_portal = _find_portal(exit_instance)
	if exit_portal == null:
		push_error("%s: Exit Poi has no Portal" % name)
	var count: int = mini(extra_pois.size(), slots.size() - 1)
	for i: int in count:
		if extra_pois[i] != null:
			slots[i + 1].add_child(extra_pois[i].instantiate())


## Rolls artifact_chance; on a hit, a locked portal to a still-missing artifact event goes on a
## random free island (preferring ones without decorations).
func _place_artifact_portal() -> void:
	if artifact_catalog == null or artifact_portal_scene == null or _rng.randf() >= artifact_chance:
		return
	var event_scene: PackedScene = artifact_catalog.roll_event(_rng)
	if event_scene == null:
		return
	var free: Array[Island] = []
	var decorated: Array[Island] = []
	for island: Island in _find_artifact_islands(self):
		if island.has_game_object:
			decorated.append(island)
		else:
			free.append(island)
	var candidates: Array[Island] = free if not free.is_empty() else decorated
	if candidates.is_empty():
		return
	var island: Island = candidates[_rng.randi_range(0, candidates.size() - 1)]
	_artifact_portal = artifact_portal_scene.instantiate() as EventPortal
	if _artifact_portal == null:
		push_error("%s: Artifact Portal Scene is not an EventPortal" % name)
		return
	_artifact_portal.event_scene = event_scene
	# A child of the island, so it rides it.
	island.add_child(_artifact_portal)
	_artifact_portal.position = island.event_portal_position.position
	_artifact_portal.set_locked(true)


## Islands that can hold the artifact portal: still ones outside PoiSlots with nothing on them.
func _find_artifact_islands(root: Node) -> Array[Island]:
	var found: Array[Island] = []
	for child: Node in root.get_children():
		if child is PoiSlot:
			continue
		if child is Island and _can_hold_artifact_portal(child as Island):
			found.append(child)
		found.append_array(_find_artifact_islands(child))
	return found


func _can_hold_artifact_portal(island: Island) -> bool:
	if island.moving_island or island.crumbling or island.event_portal_position == null:
		return false
	for child: Node in island.get_children():
		if child is Chest or child is NPC or child is Portal or child is EventPortal:
			return false
	return true


func _find_poi_slots(root: Node) -> Array[PoiSlot]:
	var found: Array[PoiSlot] = []
	for child: Node in root.get_children():
		if child is PoiSlot:
			found.append(child)
		found.append_array(_find_poi_slots(child))
	return found


func _find_portal(root: Node) -> Portal:
	if root is Portal:
		return root
	for child: Node in root.get_children():
		var portal: Portal = _find_portal(child)
		if portal != null:
			return portal
	return null


func _place_encounter() -> void:
	if not is_inside_tree():
		return
	encounter_director.encounter_cleared.connect(_on_encounter_director_encounter_cleared, CONNECT_ONE_SHOT)
	var biome: int = CustomVariables.biome_index(PlayerManager.player.stats.rift_level)
	encounter_director.populate(_find_spawn_markers(self), biome, _is_late_in_act(), _test_encounter, _test_empty)
	if encounter_director.is_cleared():
		_on_encounter_director_encounter_cleared()


## Second half of the act rolls late encounter sets.
func _is_late_in_act() -> bool:
	if route == null:
		return false
	return route.nodes_done_in_act * 2 >= route.nodes_per_act


func _find_spawn_markers(root: Node) -> Array[SpawnMarker]:
	var found: Array[SpawnMarker] = []
	for child: Node in root.get_children():
		if child is SpawnMarker:
			found.append(child)
		found.append_array(_find_spawn_markers(child))
	return found


func _on_encounter_director_encounter_cleared() -> void:
	if is_cleared:
		return
	is_cleared = true
	if is_instance_valid(_exit_counter):
		_exit_counter.queue_free()
	if exit_portal:
		exit_portal.set_locked(false)
		CombatTextSpawner.spawn(exit_portal.global_position + Vector2(0, -30), "Cleared", Color.WHITE)
	if is_instance_valid(_artifact_portal):
		_artifact_portal.set_locked(false)
	rift_cleared.emit()


func _on_encounter_director_alive_count_changed(count: int) -> void:
	if is_instance_valid(_exit_counter):
		_exit_counter.set_count(count)
