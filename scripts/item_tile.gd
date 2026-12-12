class_name ItemTile
extends Control
## Kafelek przedmiotu / slotu ekwipunku. Rysowany kodem: ikona w kolorze rzadkosci
## z czarnym konturem. Kropka w rogu pokazuje zestaw przedmiotu.

signal clicked

var item: ItemData = null
var slot_kind: int = ItemData.Slot.HELMET
var _hover := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


func setup(kind: int, tile_size: Vector2, new_item: ItemData = null) -> void:
	slot_kind = kind
	custom_minimum_size = tile_size
	set_item(new_item)


func set_item(new_item: ItemData) -> void:
	item = new_item
	if item:
		tooltip_text = item.get_summary()
	else:
		tooltip_text = "Pusty slot: %s" % ItemData.SLOT_NAMES[slot_kind]
	queue_redraw()


func _set_hover(value: bool) -> void:
	_hover = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()
		accept_event()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var rarity_col: Color = item.get_rarity_color() if item else Color(0.58, 0.52, 0.46)

	if _hover:
		Style.draw_glow(self, size * 0.5, size.x * 0.62, Style.GOLD, 2)

	var fill := Style.PANEL_DARK if item else Color("#17111d")
	if _hover:
		fill = Color("#3a2d46") if item else Color("#241b2d")
	Style.draw_card(self, rect.grow(-2.0), fill, Style.INK, 7.0, 3.0, Vector2(3.0, 4.0))

	if item:
		var inner := Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0))
		Style.draw_outline(self, Style.cut_rect_points(inner, 5.0), rarity_col, 2.0)
		# Narożnik w kolorze rzadkości.
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x - 2.0, 2.0), Vector2(size.x - 17.0, 2.0), Vector2(size.x - 2.0, 17.0),
		]), rarity_col)

	var center := size * 0.5
	var icon_scale := minf(size.x, size.y) / 74.0
	if item:
		Style.draw_slot_icon(self, item.slot, center, icon_scale, rarity_col)
		# Diament zestawu.
		var sp := Vector2(size.x - 10.0, size.y - 10.0)
		Style.draw_poly(self, PackedVector2Array([
			sp + Vector2(0.0, -5.0), sp + Vector2(5.0, 0.0), sp + Vector2(0.0, 5.0), sp + Vector2(-5.0, 0.0),
		]), ItemData.SET_COLORS[item.item_set], 1.5)
	else:
		Style.draw_slot_icon(self, slot_kind, center, icon_scale, Color(Style.EDGE, 0.16), Color(Style.EDGE, 0.30))
