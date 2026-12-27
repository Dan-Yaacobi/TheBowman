class_name NodePortal extends EventPortal
## A crossroads portal: leads into the node it carries. Uses the event portal sprite, tinted
## per node type. Danger also shows through size (never color alone), the reward type through
## an icon/name above it.

## Portal size added per danger level.
@export var size_per_danger: float = 0.15
## World pixels above the portal's center where the icon and name sit.
@export var telegraph_height: float = 52.0
## World scale of the icon above the portal; 0.6 matches the portal's own pixel size.
@export var icon_scale: float = 0.6
## Look of the boss portal shown at the crossroads after an act's last node.
@export var boss_sheet: Texture2D
@export var boss_icon: Texture2D
@export_range(0, 3) var boss_danger: int = 3

var node_data: RunNodeData
## This portal's place in the route's current gate, which holds the content it leads to.
var gate_index: int = -1
## Leads to the biome boss instead of a node.
var leads_to_boss: bool = false


func setup(_node_data: RunNodeData, _gate_index: int) -> void:
	node_data = _node_data
	gate_index = _gate_index


func setup_boss() -> void:
	leads_to_boss = true


func _ready() -> void:
	super._ready()
	if leads_to_boss:
		_set_sheet(boss_sheet)
		scale *= 1.0 + size_per_danger * boss_danger
		_add_telegraph("Boss", "", boss_icon)
		return
	if node_data == null:
		return
	if node_data.portal_sheet:
		_set_sheet(node_data.portal_sheet)
	else:
		animated_sprite_2d.self_modulate = node_data.portal_color
	scale *= 1.0 + size_per_danger * node_data.danger
	_add_telegraph(node_data.display_name, node_data.icon_text, node_data.icon)


## Swaps the spin animation onto a recoloured sheet with the base sheet's layout.
func _set_sheet(sheet: Texture2D) -> void:
	if sheet == null:
		return
	var frames: SpriteFrames = animated_sprite_2d.sprite_frames.duplicate()
	for anim: StringName in frames.get_animation_names():
		for i: int in frames.get_frame_count(anim):
			var atlas: AtlasTexture = frames.get_frame_texture(anim, i) as AtlasTexture
			if atlas == null:
				continue
			var swapped: AtlasTexture = atlas.duplicate()
			swapped.atlas = sheet
			frames.set_frame(anim, i, swapped, frames.get_frame_duration(anim, i))
	var anim_name: StringName = animated_sprite_2d.animation
	animated_sprite_2d.sprite_frames = frames
	animated_sprite_2d.play(anim_name)


func teleport_player() -> void:
	if node_data == null and not leads_to_boss:
		return
	var missing: String = _missing_gear_message()
	if missing != "":
		CombatTextSpawner.spawn(global_position, missing, Color.WHITE)
		return
	EventBus.portal_entered_sound.emit()
	if leads_to_boss:
		EventBus.boss_portal_entered.emit()
	else:
		EventBus.node_portal_entered.emit(node_data, gate_index)


## Empty when the player can enter (bow and quiver equipped).
func _missing_gear_message() -> String:
	if PlayerManager.player == null:
		return ""
	var stats: PlayerStats = PlayerManager.player.stats
	if stats.bow == null and stats.arrow == null:
		return "Equip a bow and quiver first"
	if stats.bow == null:
		return "Equip a bow first"
	if stats.arrow == null:
		return "Equip a quiver first"
	return ""


## Icon + name, kept at world scale.
func _add_telegraph(display_name: String, icon_text: String, icon_texture: Texture2D) -> void:
	var holder: Node2D = Node2D.new()
	holder.scale = Vector2.ONE / scale
	holder.position = Vector2(0.0, -telegraph_height / scale.y)
	add_child(holder)
	if icon_texture:
		# The symbol says what's behind the portal; no words.
		var icon: Sprite2D = Sprite2D.new()
		icon.texture = icon_texture
		icon.scale = Vector2(icon_scale, icon_scale)
		holder.add_child(icon)
		return
	var text: String = display_name
	if icon_text != "":
		text = "[%s]  %s" % [icon_text, text]
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	label.size = Vector2(100, 12)
	label.position = Vector2(-50, -6)
	holder.add_child(label)
