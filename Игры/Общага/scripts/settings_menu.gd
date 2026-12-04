extends Control

const Controls := preload("res://scripts/controls.gd")
const ACCENT := Color("#edc693")

var room: Node3D
var controls: Controls
var tabs: TabContainer
var resume: Button
var ps2_button: CheckButton
var fullscreen_button: CheckButton
var fast_lights_button: CheckButton
var winter_button: CheckButton
var garland_button: Button
var capture_message: Label
var binding_buttons := {}
var capture_action: StringName
var capture_slot := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.027, 0.024, 0.73)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.16
	panel.anchor_right = 0.84
	panel.anchor_top = 0.07
	panel.anchor_bottom = 0.93
	panel.add_theme_stylebox_override("panel", _style(Color("#191919"), Color("#50473d"), 24))
	add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Label.new()
	title.text = "Настройки"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	resume = _button("Продолжить игру  ·  Esc", _close)
	header.add_child(resume)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_stylebox_override("panel", _style(Color("#252320"), Color("#38322d"), 16))
	tabs.add_theme_stylebox_override("tab_selected", _style(Color("#50402f"), ACCENT, 10))
	tabs.add_theme_stylebox_override("tab_unselected", _style(Color("#22201e"), Color("#38322d"), 10))
	content.add_child(tabs)
	_build_graphics()
	_build_bindings()
	_build_room()
	_sync_graphics()
	tabs.tab_changed.connect(_cancel_capture.unbind(1))
	hide()


func _build_graphics() -> void:
	var page := _page("Графика")
	ps2_button = _toggle(page, "Режим PlayStation 2", room._set_ps2_enabled)
	var detail := Label.new()
	detail.text = "Эффект низкого разрешения и цветовой палитры PS2."
	detail.add_theme_color_override("font_color", Color("#cec1b4"))
	page.add_child(detail)
	fullscreen_button = _toggle(page, "Полноэкранный режим", room._set_fullscreen)
	fast_lights_button = _toggle(page, "Облегчённые тени", room._set_fast_lights_preference)


func _build_bindings() -> void:
	var page := _page("Привязка клавиш")
	var tools := HBoxContainer.new()
	page.add_child(tools)
	capture_message = Label.new()
	capture_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	capture_message.add_theme_color_override("font_color", ACCENT)
	capture_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	capture_message.custom_minimum_size.y = 44
	tools.add_child(capture_message)
	tools.add_child(_button("По умолчанию", _reset_bindings))
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	scroll.add_child(rows)

	var titles := ["Общие действия", "Прогулка", "Свободная камера"]
	for index in controls.sections.size():
		var heading := Label.new()
		heading.text = titles[index]
		heading.add_theme_color_override("font_color", ACCENT)
		rows.add_child(heading)
		for action in controls.sections[index]:
			var row := HBoxContainer.new()
			rows.add_child(row)
			var name_label := Label.new()
			name_label.text = controls.label(action)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(name_label)
			binding_buttons[action] = []
			for slot in 2:
				var binding := _button("", _start_capture.bind(action, slot))
				binding.custom_minimum_size.x = 115
				binding.tooltip_text = "Назначить клавишу или кнопку мыши"
				row.add_child(binding)
				binding_buttons[action].append(binding)
				var clear := _button("×", _clear_binding.bind(action, slot))
				clear.custom_minimum_size.x = 32
				clear.tooltip_text = "Очистить привязку"
				row.add_child(clear)
	_refresh_bindings()


func _build_room() -> void:
	var page := _page("Комната")
	winter_button = _toggle(page, "Зимний режим", _set_winter)
	garland_button = _button("Режимы и яркость гирлянд", _open_garland)
	page.add_child(garland_button)


func _page(title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = title
	page.add_theme_constant_override("separation", 10)
	tabs.add_child(page)
	return page


func _button(title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 34
	button.add_theme_stylebox_override("normal", _style(Color("#34302b"), Color("#544b41"), 8))
	button.add_theme_stylebox_override("hover", _style(Color("#50402f"), ACCENT, 8))
	button.add_theme_stylebox_override("pressed", _style(Color("#604729"), ACCENT, 8))
	button.pressed.connect(callback)
	return button


func _toggle(page: VBoxContainer, title: String, callback: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.text = title
	button.custom_minimum_size.y = 38
	button.toggled.connect(callback)
	page.add_child(button)
	return button


func _style(background: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding / 2.0
	style.content_margin_bottom = padding / 2.0
	return style


func open(controls_tab := false) -> void:
	if controls_tab:
		tabs.current_tab = 1
	_sync_graphics()
	_sync_winter()
	_refresh_bindings()
	_cancel_capture()
	show()
	resume.grab_focus()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close() -> void:
	_cancel_capture()
	hide()
	get_tree().paused = false
	room._capture_mouse()


func _sync_graphics() -> void:
	ps2_button.set_pressed_no_signal(room.ps2_effect.visible)
	fullscreen_button.set_pressed_no_signal(room._is_fullscreen())
	fast_lights_button.set_pressed_no_signal(room.fast_lights)


func _set_winter(enabled: bool) -> void:
	room._set_winter(enabled)
	_sync_winter()


func _sync_winter() -> void:
	winter_button.set_pressed_no_signal(room.winter_controller.enabled)
	garland_button.disabled = not room.winter_controller.enabled


func _open_garland() -> void:
	hide()
	room._open_garland_menu()


func return_from_garland() -> void:
	show()
	garland_button.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if Controls.escape(event):
		if capture_action.is_empty():
			_close()
		else:
			_cancel_capture()
		get_viewport().set_input_as_handled()
	elif not capture_action.is_empty() and event.is_pressed() and not event.is_echo():
		var code := Controls.event_code(event)
		if code != 0:
			var message := controls.rebind(capture_action, capture_slot, code)
			_finish_capture(message)
		get_viewport().set_input_as_handled()


func _start_capture(action: StringName, slot: int) -> void:
	capture_action = action
	capture_slot = slot
	_refresh_bindings()
	binding_buttons[action][slot].text = "Нажмите…"
	capture_message.text = "Нажмите клавишу или кнопку мыши. Esc — отмена."


func _cancel_capture() -> void:
	_finish_capture("Выберите одну из двух привязок рядом с действием.")


func _finish_capture(message: String) -> void:
	capture_action = &""
	_refresh_bindings()
	capture_message.text = message


func _clear_binding(action: StringName, slot: int) -> void:
	_finish_capture(controls.rebind(action, slot, 0))


func _reset_bindings() -> void:
	_finish_capture(controls.reset())


func _refresh_bindings() -> void:
	for action in binding_buttons:
		for slot in 2:
			binding_buttons[action][slot].text = controls.slot_name(action, slot)
