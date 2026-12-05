class_name FireDashAbility extends PlayerAbility

# Scale of the fireball sprite under the player. 2 cancels the player's 0.5 scale, so the
# pixel art shows 1:1 in the world.
@export var aura_scale: float = 2.0
# Where the fireball's head sits relative to the player's origin (local, unscaled pixels).
@export var aura_offset: Vector2 = Vector2.ZERO
# Dash power change while equipped, as a fraction (0.25 = +25%, -0.2 = -20%).
@export var dash_power_bonus: float = 0.0

var aura: FireAura
const FIRE_AURA = preload("uid://b0dj5ub6j4qqg")
const DASH_POWER_BUFF_KEY: String = "fire_dash_power"

func on_equipped() -> void:
	aura = FIRE_AURA.instantiate()
	aura.ability = self
	aura.setup(aura_scale, aura_offset)
	PlayerManager.player.add_child(aura)
	EventBus.dash_ended.connect(_on_dash_ended)
	if dash_power_bonus != 0.0:
		PlayerManager.player.stats.dash_power.add_buff(DASH_POWER_BUFF_KEY.hash(), dash_power_bonus, Stat.buff_type.MULTIPLICATIVE)

func on_unequipped() -> void:
	PlayerManager.player.stats.dash_power.remove_buff_completly(DASH_POWER_BUFF_KEY.hash(), Stat.buff_type.MULTIPLICATIVE)
	EventBus.dash_ended.disconnect(_on_dash_ended)
	if is_instance_valid(aura):
		aura.queue_free()
	aura = null

func get_tooltip() -> String:
	return "Turns into a fireball when dashing"

func get_tooltip_color() -> Color:
	return Color.ORANGE_RED
	
func activate_ability(_target: Node2D = null , _activator: Node2D = null, _result: DamageResult = null) -> void:
	if is_instance_valid(aura):
		aura.ignite()
		
func _on_dash_ended() -> void:
	if is_instance_valid(aura):
		aura.extinguish()
