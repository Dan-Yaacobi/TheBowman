class_name PoisonCloud extends Node2D
## A toxic cloud that poisons enemies inside it. It grows from start_radius to max_radius
## while it lives, fades in, and fades out at the end. The looping cloud sprite is scaled
## to match the poison area.

@onready var area: Area2D = $Area2D
@onready var collision_shape: CollisionShape2D = $Area2D/CollisionShape2D
@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

@export var start_radius: float = 30.0
@export var max_radius: float = 80.0
## Pixels per second the poison area grows by
@export var grow_speed: float = 30.0
## Seconds before it's gone, fades included
@export var lifetime: float = 2.4
@export var fade_in_time: float = 0.2
@export var fade_out_time: float = 0.5
## Radius (texture pixels) of the cloud drawn in one sprite frame, so the art matches the area
@export var art_radius: float = 28.0

const POISON_DEBUFF = preload("uid://dw404fcvhcw52")

## Set true by whoever spawns it; it grows and poisons once it's in the tree.
var emitting: bool = false
## The bow's color bonus, set by the Poison Gauge before it's added.
var damage_mult: float = 1.0
var _radius: float = 0.0


func _ready() -> void:
	_radius = start_radius
	# Own copy: instances of one scene share the shape resource
	collision_shape.shape = collision_shape.shape.duplicate()
	_apply_radius()
	area.body_entered.connect(poison_damage)
	animation_player.play(&"Loop")
	# Each cloud starts at a different point of the loop so overlapping clouds don't sync up
	animation_player.seek(randf() * animation_player.current_animation_length, true)
	_play_fades()


func _play_fades() -> void:
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, fade_in_time)
	tween.tween_interval(maxf(lifetime - fade_in_time - fade_out_time, 0.0))
	tween.tween_property(self, "modulate:a", 0.0, fade_out_time)
	tween.tween_callback(queue_free)


func poison_damage(_body: Node2D) -> void:
	if _body is Enemy:
		var poison: PoisonDebuff = POISON_DEBUFF.instantiate()
		@warning_ignore("narrowing_conversion")
		poison.poison_damage = maxi(1, roundi(PlayerManager.player.stats.poison_damage.value() * damage_mult))
		var duration: float = PlayerManager.player.stats.poison_duration.value()
		var ticks: float = PlayerManager.player.stats.dot_ticks("poison")
		_body.apply_debuff(poison, CustomVariables.POISON_DEBUFF_ID, duration, ticks)


func _physics_process(delta: float) -> void:
	if emitting and _radius < max_radius:
		_radius = minf(_radius + grow_speed * delta, max_radius)
		_apply_radius()


func _apply_radius() -> void:
	(collision_shape.shape as CircleShape2D).radius = _radius
	sprite.scale = Vector2.ONE * (_radius / art_radius)
