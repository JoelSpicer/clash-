class_name SoundButton
extends Button

var _press_tween: Tween = null


func _ready() -> void:
	mouse_entered.connect(_on_hover)
	pressed.connect(_on_pressed)
	focus_entered.connect(_on_hover)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	mouse_exited.connect(_on_button_up)


func _on_hover() -> void:
	if not disabled:
		AudioManager.play_sfx("ui_hover", 0.08)


func _on_pressed() -> void:
	AudioManager.play_sfx("ui_click")


func _on_button_down() -> void:
	if disabled or DisplayServer.get_name() == "headless":
		return
	pivot_offset = size / 2.0
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	_press_tween = create_tween()
	_press_tween.tween_property(self, "scale", Vector2(0.96, 0.96), 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_button_up() -> void:
	if DisplayServer.get_name() == "headless" or scale == Vector2.ONE:
		return
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	_press_tween = create_tween()
	_press_tween.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
