class_name RunNodeData extends Resource
## One kind of node a crossroads portal can lead to. A node's content (which layout, which
## event) is picked when its gate is rolled, so a reloaded crossroads leads to the same places.

enum Type { COMBAT, ELITE, EVENT, REST }

@export var display_name: String = ""
@export var type: Type = Type.COMBAT
## The GameWorld scene played for this node. With events, the host that plays the picked event
## (EventNode). Ignored when layouts has entries.
@export var scene: PackedScene
## Hand-made layouts (e.g. combat rifts); the picked one is the node's world.
@export var layouts: Array[PackedScene] = []
## Events hosted by scene (EventNode); one is picked by weight among those eligible.
@export var events: Array[EventEntry] = []
## Biomes this node can show up in. None ticked = every biome.
@export_flags("Dirt", "Snow", "Hell") var biomes: int = 0

@export_group("Pacing")
## A layout or event played once can't come back in the same act.
@export var no_repeats: bool = true
## Times this node can be taken per act. -1 = no cap.
@export var max_per_act: int = -1

@export_group("Telegraph")
## 0 = safe (rest) .. 3 = very dangerous. Drives portal size and particle density.
@export_range(0, 3) var danger: int = 1
## Shown above the portal: what's behind it, as a symbol.
@export var icon: Texture2D
## Shown above the portal when there's no icon.
@export var icon_text: String = ""
## Tint for the portal when it has no portal_sheet of its own.
@export var portal_color: Color = Color.WHITE
## Recoloured portal sprite sheet, same layout as the base portal sheet. Empty = base sheet tinted by portal_color.
@export var portal_sheet: Texture2D


func appears_in(biome: int) -> bool:
	return biomes == 0 or (biomes & (1 << biome)) != 0


## True when the node picks one of several layouts or events when its gate is rolled.
func has_content_pool() -> bool:
	return not layouts.is_empty() or not events.is_empty()


## Picks this node's content for a gate: a layout or an event scene, never one in excluded.
## Null when nothing is left (the node can't be offered). Nodes without a content pool
## return scene.
func pick_content(excluded: Array[PackedScene], level: int, rng: RandomNumberGenerator) -> PackedScene:
	if not has_content_pool():
		return scene
	var options: Array[PackedScene] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for layout: PackedScene in layouts:
		if layout and not excluded.has(layout):
			options.append(layout)
			weights.append(1.0)
	for entry: EventEntry in events:
		if entry == null or not entry.is_eligible(level) or entry.scene == null:
			continue
		if excluded.has(entry.scene) or entry.base_weight <= 0.0:
			continue
		options.append(entry.scene)
		weights.append(entry.base_weight)
	if options.is_empty():
		return null
	return options[rng.rand_weighted(weights)]


## The world played for this node with the given content: the layout itself, or the host scene
## for events and plain nodes.
func get_world_scene(content: PackedScene) -> PackedScene:
	if not layouts.is_empty():
		return content
	return scene
