class_name FireAura extends Sprite2D

# Fireball shown over the player while dashing (the player "becomes" it). Built and added
# in code by FireDashAbility, so the player scene doesn't need it.
# The art points right; it turns to the player's actual velocity in 8 directions (pixel art
# turned to odd angles goes jaggy) and mirrors instead of flipping upside down, so it also
# trails nicely while fading out after the dash ends.
const BURN_DEBUFF = preload("uid://caiebherwxilx")
## Where the fireball's head sits in a frame, from the frame's centre, when facing right
const HEAD_OFFSET: Vector2 = Vector2(-27.5, -2.0)
const DIRECTIONS: int = 8

@onready var hurt_box: HurtBox = $HurtBox
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var fade_in: float = 0.05
## The ring's ability; its power() (color bonus) scales the burn. Read on every ignite and hit.
var ability: PlayerAbility
var fade_out: float = 0.15
## Time for the fireball to grow from start_scale to full size when a dash starts.
@export var grow_time: float = 0.12
## Size the fireball starts at, as a fraction of full size. The hurt box is a child, so it grows with it.
@export var start_scale: float = 0.3

var tween: Tween
var full_scale: Vector2 = Vector2.ONE

func setup(_scale: float, _offset: Vector2) -> void:
	full_scale = Vector2.ONE * _scale
	scale = full_scale
	position = _offset

func _ready() -> void:
	modulate.a = 0.0
	hide()
	set_process(false)
	hurt_box.base_damage = _burn_damage()
	hurt_box.add_after_effect(apply_burn)

func ignite() -> void:
	hurt_box.base_damage = _burn_damage()
	hurt_box.monitoring = true
	show()
	animation_player.play(&"Loop")
	set_process(true)
	_update_direction()
	_fade_to(1.0, fade_in)
	scale = full_scale * start_scale
	tween.parallel().tween_property(self, "scale", full_scale, grow_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func extinguish() -> void:
	hurt_box.monitoring = false
	_fade_to(0.0, fade_out)
	tween.tween_callback(_on_extinguished)

func _on_extinguished() -> void:
	set_process(false)
	animation_player.stop()
	hide()

func _process(_delta: float) -> void:
	_update_direction()

func _update_direction() -> void:
	var velocity: Vector2 = PlayerManager.player.velocity
	# Keep the last direction when nearly stopped, so the tail doesn't snap.
	if velocity.length() <= 10.0:
		return
	var step: float = TAU / DIRECTIONS
	var angle: float = roundf(velocity.angle() / step) * step
	var left: bool = cos(angle) < -0.01
	flip_h = left
	# Mirrored art points left (PI), so it turns by what's left over
	rotation = wrapf(angle - PI, -PI, PI) if left else angle
	offset = Vector2(-HEAD_OFFSET.x if left else HEAD_OFFSET.x, HEAD_OFFSET.y)

func _fade_to(target: float, duration: float) -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "modulate:a", target, duration)

func apply_burn(enemy: Enemy, _parent, _result) -> void:
	var burn_debuff: BurnDebuff = BURN_DEBUFF.instantiate()
	burn_debuff.set_damage(_burn_damage())
	var duration = PlayerManager.player.stats.burn_duration.value()
	var ticks = PlayerManager.player.stats.dot_ticks("burn")
	enemy.apply_debuff(burn_debuff,CustomVariables.BURN_DEBUFF_ID,duration,ticks)

func _burn_damage() -> int:
	var mult: float = ability.power() if ability else 1.0
	return maxi(1, roundi(PlayerManager.player.stats.burn_damage.value() * mult))
