@tool
class_name PoiSlot extends LevelPiece
## Where a point of interest (exit portal island, chest island, scroll island...) can go in a
## combat layout. The slot never moves: CombatRift decides which point of interest lands on
## which slot, always placing the exit first.
## In the editor: yellow outline = rough footprint of the island that will appear here.
## Snaps to other pieces' connectors like any LevelPiece.

const OUTLINE_COLOR: Color = Color(1.0, 0.85, 0.3, 0.8)
const OUTLINE_RECT: Rect2 = Rect2(-22, -3, 44, 12)
const OUTLINE_WIDTH: float = 1.0


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_rect(OUTLINE_RECT, OUTLINE_COLOR, false, OUTLINE_WIDTH)
