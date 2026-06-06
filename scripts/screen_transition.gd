extends CanvasLayer
class_name ScreenTransition

var overlay: ColorRect


func _ready() -> void:
	layer = 100
	overlay = ColorRect.new()
	overlay.color = Color(0.006, 0.008, 0.018, 1.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.anchor_right = 1.0
	overlay.anchor_bottom = 1.0
	add_child(overlay)
	fade_in()


func fade_in(duration: float = 0.26) -> void:
	overlay.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(overlay, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished


func fade_out(duration: float = 0.20) -> void:
	overlay.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
