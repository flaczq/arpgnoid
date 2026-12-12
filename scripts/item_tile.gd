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
	var bg := Style.BTN_HOVER if _hover else Style.PANEL_DARK
	var sb := Style.box(bg, 3, 10)
	if item:
		sb.border_color = item.get_rarity_color()
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	var center := size * 0.5
	var icon_scale := minf(size.x, size.y) / 72.0
	if item:
		Style.draw_slot_icon(self, item.slot, center, icon_scale, item.get_rarity_color())
		Style.draw_disc(self, Vector2(size.x - 11.0, size.y - 11.0), 7.0, ItemData.SET_COLORS[item.item_set], 2.0)
	else:
		Style.draw_slot_icon(self, slot_kind, center, icon_scale, Color(0.84, 0.8, 0.74), Color(0, 0, 0, 0.3))
