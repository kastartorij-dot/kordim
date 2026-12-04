extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _run() -> void:
	var path := "user://test-ps2-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var packed := load("res://scenes/dorm.tscn") as PackedScene
	var scene = packed.instantiate()
	scene.video_settings_path = path
	root.add_child(scene)
	if not _check(scene.ps2_effect.visible and scene.settings_menu.ps2_button.button_pressed, "PS2 должен быть включён без сохранённых настроек"): return
	if not _check(scene.ps2_effect.layer < scene.settings_menu.get_parent().layer, "PS2 затрагивает интерфейс"): return
	var overlay := scene.ps2_effect.get_child(0) as ColorRect
	if not _check(overlay != null and overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE and overlay.material is ShaderMaterial, "Экранный эффект перехватывает управление или не назначен"): return
	var original_fog: bool = scene.room_environment.fog_enabled
	scene.settings_menu.ps2_button.button_pressed = false
	if not _check(not scene.ps2_effect.visible and scene.room_environment.fog_enabled == original_fog, "Переключатель не сработал или изменил туман в сцене"): return
	root.remove_child(scene)
	scene.free()

	scene = packed.instantiate()
	scene.video_settings_path = path
	root.add_child(scene)
	if not _check(not scene.ps2_effect.visible and not scene.settings_menu.ps2_button.button_pressed, "Графика не запомнилась после перезапуска"): return
	scene.settings_menu.ps2_button.button_pressed = true
	var config := ConfigFile.new()
	if not _check(config.load(path) == OK and config.get_value("video", "ps2", false) == true and scene.ps2_effect.visible, "Повторное включение режима не сохранилось"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PS2 OK: режим по умолчанию, переключение и сохранение; HUD выше эффекта; туман не меняется")
	quit()
