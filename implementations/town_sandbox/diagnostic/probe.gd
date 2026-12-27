extends Node3D
## Stage A only. No NPC, world state or save file.
var message := Label.new()
var sample: Node3D

func _ready() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(1.7, 1.65, 2.45)
	camera.look_at(Vector3(0, 0.53, 0))
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-46, -25, 0)
	add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2, 1, 2)
	fill.light_energy = 2
	add_child(fill)
	RenderingServer.set_default_clear_color(Color("152938"))
	var file: String = get_script().resource_path.get_base_dir().path_join("probe.glb")
	if ResourceLoader.exists(file):
		sample = load(file).instantiate()
	else:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(file.get_base_dir() + "/../.local/probe.glb", state) != OK:
			finish(false, "GLB missing")
			return
		sample = document.generate_scene(state)
	add_child(sample)
	var heading := Label.new()
	heading.text = "TOWN SANDBOX     /     Проверка подключения"
	heading.position = Vector2(32, 24)
	heading.add_theme_font_size_override("font_size", 24)
	add_child(heading)
	message.position = Vector2(32, 68)
	message.add_theme_font_size_override("font_size", 18)
	message.text = "Объект Blender  •  Локальный режим"
	add_child(message)
	if not "--live" in OS.get_cmdline_user_args():
		finish(true, message.text)
		return
	message.text = "ChatGPT  •  Ожидание ответа…"
	var path := OS.get_environment("HOME") + "/.config/language-life-sim-town/session.json"
	if not FileAccess.file_exists(path):
		finish(false, "Запустите ./town serve")
		return
	var session = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not session is Dictionary or not str(session.get("endpoint", "")).begins_with("127.0.0.1:") or not str(session.endpoint).substr(10).is_valid_int():
		finish(false, "Некорректный адрес сервиса")
		return
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 90
	http.max_redirects = 0
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + str(session.secret)])
	if http.request("http://" + session.endpoint + "/interpret", headers, HTTPClient.METHOD_POST, JSON.stringify({"text":"Kannst du mir helfen?"})) != OK:
		finish(false, "Сервис недоступен")
		return
	var result = await http.request_completed
	var body = JSON.parse_string(result[3].get_string_from_utf8())
	if result[0] != HTTPRequest.RESULT_SUCCESS or result[1] != 200 or not body is Dictionary:
		finish(false, str(body.get("error","Сбой запроса")) if body is Dictionary else "Нет ответа")
		return
	var m: Dictionary = body.meaning
	var ok: bool = m.status == "clear" and m.act == "help" and m.actor == "npc" and m.recipient == "player" and not m.negated and m.modality == "request"
	print("BRIDGE ", body)
	finish(ok, "ChatGPT  •  %s  •  %d мс  •  запрос №%d  •  %s токенов" % [body.model, body.ms, body.used, str(body.usage.get("total_tokens", "—"))])

func _process(delta: float) -> void:
	if sample: sample.rotate_y(delta * 0.38)

func finish(ok: bool, detail: String) -> void:
	message.text = ("PASS   " if ok else "FAIL   ") + detail
	message.modulate = Color("8DEBCC") if ok else Color("FFA487")
	print("DIAGNOSTIC ", message.text)
	if "--check" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("TOWN_CAPTURE"))
		get_tree().quit(0 if ok else 1)
