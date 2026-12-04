extends RefCounted
## Положительное число — физическая клавиша, отрицательное — кнопка мыши.

const COMMON := {
	&"dorm_forward": ["Вперёд", KEY_W, KEY_UP],
	&"dorm_back": ["Назад", KEY_S, KEY_DOWN],
	&"dorm_left": ["Влево", KEY_A, KEY_LEFT],
	&"dorm_right": ["Вправо", KEY_D, KEY_RIGHT],
	&"dorm_run": ["Бег / быстрый полёт камеры", KEY_SHIFT],
	&"dorm_view_bed": ["Ракурс у кровати", KEY_2],
	&"dorm_view_balcony": ["Ракурс на лоджии", KEY_3],
	&"dorm_view_door": ["Ракурс у двери", KEY_4],
	&"dorm_lighting": ["День, вечер, ночь", KEY_L],
	&"dorm_lamp_color": ["Цвет ночника", KEY_N],
	&"dorm_strip": ["Цвет лент и кулеров", KEY_B],
	&"dorm_fast_lights": ["Облегчённые тени", KEY_P],
	&"dorm_fullscreen": ["Полноэкранный режим", KEY_F11],
	&"dorm_controls": ["Открыть привязку клавиш", KEY_H],
}
const WALK := {
	&"dorm_jump": ["Прыжок / встать", KEY_SPACE],
	&"dorm_crouch": ["Присесть", KEY_CTRL],
	&"dorm_interact": ["Взаимодействовать / встать", KEY_E],
	&"dorm_lamp": ["Настроить ночник", -MOUSE_BUTTON_LEFT],
	&"dorm_view_room": ["Ракурс комнаты", KEY_5],
	&"dorm_save": ["Сохранить прогулку", KEY_F5],
	&"dorm_load": ["Загрузить прогулку", KEY_F9],
	&"dorm_pack": ["Достать пачку", KEY_1],
	&"dorm_drag": ["Сделать затяжку", -MOUSE_BUTTON_LEFT],
	&"dorm_ash": ["Стряхнуть пепел", KEY_G],
	&"dorm_stow": ["Убрать пачку или сигарету", KEY_C],
}
const INSPECT := {
	&"dorm_camera_down": ["Опустить камеру", KEY_Q],
	&"dorm_camera_up": ["Поднять камеру", KEY_E],
	&"dorm_inspect_room": ["Ракурс комнаты", KEY_1],
}
const MOUSE_NAMES := {
	-MOUSE_BUTTON_LEFT: "ЛКМ", -MOUSE_BUTTON_RIGHT: "ПКМ",
	-MOUSE_BUTTON_MIDDLE: "СКМ", -MOUSE_BUTTON_XBUTTON1: "Мышь 4",
	-MOUSE_BUTTON_XBUTTON2: "Мышь 5",
}

var path: String
var bindings: Dictionary
var sections := [COMMON, WALK, INSPECT]


func _init(file_path: String) -> void:
	path = file_path
	bindings = defaults()
	var config := ConfigFile.new()
	if config.load(path) == OK:
		var saved: Variant = config.get_value("controls", "bindings", {})
		if saved is Dictionary:
			for action in bindings:
				var slots: Variant = saved.get(action)
				if slots is Array and slots.size() == 2 and _valid_code(slots[0]) and _valid_code(slots[1]):
					bindings[action] = slots
			if not _valid_bindings():
				bindings = defaults()
	_apply()


func defaults() -> Dictionary:
	var result := {}
	for section in sections:
		for action in section:
			var item: Array = section[action]
			result[action] = [item[1], item[2] if item.size() > 2 else 0]
	return result


func label(action: StringName) -> String:
	for section in sections:
		if section.has(action):
			return section[action][0]
	return ""


func slot_name(action: StringName, slot: int) -> String:
	return code_name(bindings[action][slot])


func rebind(action: StringName, slot: int, code: int) -> String:
	if not _valid_code(code):
		return "Выберите клавишу или кнопку мыши."
	var previous := bindings.duplicate(true)
	var swapped := PackedStringArray()
	var old_code: int = bindings[action][slot]
	if old_code == code:
		return "Клавиша уже назначена."
	if code != 0:
		for other in bindings:
			if not _conflicts(action, other):
				continue
			var other_slot: int = bindings[other].find(code)
			if other_slot != -1:
				bindings[other][other_slot] = old_code
				swapped.append(label(other))
	bindings[action][slot] = code
	# У клавиши, общей для разных режимов, может быть два владельца.
	# Сохраняем прежнюю схему, если обмен создал бы новое пересечение.
	if not _valid_bindings():
		bindings = previous
		return "Клавиша занята. Сначала очистите её в строке другого действия."
	if _save() != OK:
		bindings = previous
		return "Не удалось сохранить привязки."
	_apply()
	if not swapped.is_empty():
		return "Обновлены также привязки: %s." % ", ".join(swapped)
	return "Привязка сохранена."


func reset() -> String:
	var previous := bindings
	bindings = defaults()
	if _save() != OK:
		bindings = previous
		return "Не удалось сохранить привязки."
	_apply()
	return "Восстановлены стандартные привязки."


func _save() -> Error:
	var config := ConfigFile.new()
	config.set_value("controls", "bindings", bindings)
	return config.save(path)


func _conflicts(first: StringName, second: StringName) -> bool:
	if (WALK.has(first) and INSPECT.has(second)) or (INSPECT.has(first) and WALK.has(second)):
		return false
	# Ночник и затяжка делят ЛКМ. Взаимодействие выбирается по состоянию сигареты.
	return not (first in [&"dorm_lamp", &"dorm_drag"] and second in [&"dorm_lamp", &"dorm_drag"] and first != second)


func _valid_bindings() -> bool:
	var owners := {}
	for action in bindings:
		for code in bindings[action]:
			if code == 0:
				continue
			for other in owners.get(code, []):
				if _conflicts(action, other):
					return false
			if not owners.has(code):
				owners[code] = []
			owners[code].append(action)
	return true


func _apply() -> void:
	for action in bindings:
		if InputMap.has_action(action):
			Input.action_release(action)
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action)
		for code in bindings[action]:
			if code > 0:
				var key := InputEventKey.new()
				key.physical_keycode = code
				InputMap.action_add_event(action, key)
			elif code < 0:
				var button := InputEventMouseButton.new()
				button.button_index = -code
				InputMap.action_add_event(action, button)


static func event_code(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if event is InputEventMouseButton and MOUSE_NAMES.has(-event.button_index):
		return -event.button_index
	return 0


static func code_name(code: int) -> String:
	if code == 0:
		return "—"
	if code < 0:
		return MOUSE_NAMES[code]
	match code:
		KEY_SPACE: return "Пробел"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
	var layout_key := code if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(layout_key if layout_key != 0 else code)


static func escape(event: InputEvent) -> bool:
	return event is InputEventKey and event.is_pressed() and not event.is_echo() and event_code(event) == KEY_ESCAPE


static func _valid_code(code: Variant) -> bool:
	return code is int and (code == 0 or MOUSE_NAMES.has(code)
		or (code > 0 and code != KEY_ESCAPE and not OS.get_keycode_string(code).is_empty()))
