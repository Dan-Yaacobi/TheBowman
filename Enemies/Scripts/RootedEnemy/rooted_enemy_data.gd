class_name RootedEnemyData extends EnemyData
## Shared tuning for enemies rooted on an island (pine tree, obsidian spire).

@export_subgroup("Rooted")
## Wakes when the player gets this close (pixels)
@export var wake_range: float = 150.0
## Attacks only while the player is this close. Once awake it never sleeps again: out of
## range it just waits until it can attack.
@export var attack_range: float = 220.0
