extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok


func _run() -> void:
	var path := "user://test-controls-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var packed := load("res://scenes/dorm.tscn") as PackedScene
	var room = packed.instantiate()
	room.controls_settings_path = path
	root.add_child(room)
	await process_frame
	var menu = room.settings_menu
	if not _check(not menu.visible and not paused, "Настройки видны при старте"): return
	_key(KEY_ESCAPE)
	if not _check(menu.visible and paused, "Esc не открыл меню паузы"): return
	await _shot("настройки-графика")

	menu.tabs.current_tab = 1
	await process_frame
	await _shot("настройки-клавиши")
	_click(menu.binding_buttons[&"dorm_forward"][0])
	if not _check(menu.capture_action == &"dorm_forward", "Нажатие ячейки не начало выбор привязки"): return
	_key(KEY_ESCAPE)
	if not _check(paused and menu.capture_action.is_empty(), "Esc закрыл меню вместо отмены выбора"): return
	_click(menu.binding_buttons[&"dorm_forward"][0])
	_key(KEY_J)
	if not _check(menu.capture_action.is_empty() and _matches(KEY_J, &"dorm_forward") and not _matches(KEY_W, &"dorm_forward") and _matches(KEY_UP, &"dorm_forward"), "Замена одной из двух привязок не сработала"): return
	menu._start_capture(&"dorm_forward", 0)
	_key(KEY_S)
	if not _check(_matches(KEY_S, &"dorm_forward") and _matches(KEY_J, &"dorm_back"), "При конфликте клавиши не поменялись местами"): return
	menu._start_capture(&"dorm_crouch", 0)
	_mouse(MOUSE_BUTTON_RIGHT, Vector2(10, 10))
	if not _check(InputMap.action_has_event(&"dorm_crouch", _mouse_event(MOUSE_BUTTON_RIGHT, Vector2.ZERO, true)), "Кнопка мыши не назначена"): return
	menu._start_capture(&"dorm_controls", 0)
	_key(KEY_K)
	_key(KEY_ESCAPE)
	if not _check(not menu.visible and not paused, "Повторный Esc не вернул в игру"): return
	if DisplayServer.get_name() != "headless":
		for frame in 15:
			await physics_frame
		var start: Vector3 = room.player.position
		Input.parse_input_event(_key_event(KEY_S, true))
		for frame in 26:
			await physics_frame
		Input.parse_input_event(_key_event(KEY_S, false))
		if not _check(room.player.position.x > start.x + 0.4, "Новая клавиша не перемещает игрока вперёд"): return
	_key(KEY_K)
	if not _check(paused and menu.tabs.current_tab == 1, "Горячая клавиша не открыла привязки"): return
	menu.tabs.current_tab = 2
	menu.winter_button.button_pressed = true
	menu.garland_button.pressed.emit()
	if not _check(paused and not menu.visible and room.garland_menu.visible, "Настройки гирлянды не открылись в меню паузы"): return
	_key(KEY_ESCAPE)
	if not _check(paused and menu.visible and not room.garland_menu.visible, "Гирлянды не вернули в настройки"): return
	_key(KEY_ESCAPE)
	room.free()

	room = packed.instantiate()
	room.controls_settings_path = path
	root.add_child(room)
	if not _check(_matches(KEY_S, &"dorm_forward") and _matches(KEY_J, &"dorm_back"), "Привязки не сохранились между запусками"): return
	_key(KEY_ESCAPE)
	room.settings_menu._clear_binding(&"dorm_forward", 0)
	if not _check(not _matches(KEY_S, &"dorm_forward") and _matches(KEY_UP, &"dorm_forward"), "Очистка убрала обе привязки или не сработала"): return
	room.settings_menu._reset_bindings()
	if not _check(_matches(KEY_W, &"dorm_forward") and _matches(KEY_S, &"dorm_back"), "Сброс привязок не сработал"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Настройки OK: пауза, клавиатура и мышь, отмена, обмен, сохранение, сброс, гирлянды")
	quit()


func _matches(code: Key, action: StringName) -> bool:
	return InputMap.event_is_action(_key_event(code, true), action)


func _key(code: Key) -> void:
	root.push_input(_key_event(code, true), true)
	root.push_input(_key_event(code, false), true)


func _key_event(code: Key, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	return event


func _click(button: Button) -> void:
	_mouse(MOUSE_BUTTON_LEFT, button.get_global_rect().get_center())


func _mouse(button: MouseButton, position: Vector2) -> void:
	root.push_input(_mouse_event(button, position, true), true)
	root.push_input(_mouse_event(button, position, false), true)


func _mouse_event(button: MouseButton, position: Vector2, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position = position
	event.global_position = position
	event.button_index = button
	event.pressed = pressed
	return event


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().has("--settings-shots"):
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("res://shots")
		root.get_texture().get_image().save_png("res://shots/" + name + ".png")
