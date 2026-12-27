extends Node
## Only the ephemeral loopback session reaches Godot.
signal completed(id: String, result: Dictionary)
var current: HTTPRequest
var turn_id := ""
signal refreshed
var model := ""
var used := 0
var available := false
var problem := ""
var checking := false
var file := OS.get_environment("HOME") + "/.config/language-life-sim-town/session.json"

func _ready() -> void:
	refresh()

func request(route: String, body: Dictionary) -> HTTPRequest:
	if not FileAccess.file_exists(file): return null
	var session = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not session is Dictionary or not str(session.get("endpoint","")).begins_with("127.0.0.1:") or not str(session.endpoint).substr(10).is_valid_int() or not session.has("secret"): return null
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 90 if route == "turn" else 15
	http.max_redirects = 0
	http.body_size_limit = 16384
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + str(session.secret)])
	if http.request("http://" + session.endpoint + "/" + route, headers, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		return null
	return http

func decode(response) -> Dictionary:
	if response[0] != HTTPRequest.RESULT_SUCCESS: return {"error":"Нет ответа от сервиса"}
	var data = JSON.parse_string(response[3].get_string_from_utf8())
	if not data is Dictionary: return {"error":"Неверный формат ответа"}
	if response[1] != 200: return {"error":str(data.get("error","HTTP "+str(response[1])))}
	return data

func refresh() -> void:
	if checking: return
	checking=true
	var http := request("status",{})
	available = false
	problem = "Нет связи с ChatGPT. Проверьте подключение в меню."
	if not http:
		checking=false
		refreshed.emit()
		return
	var result := decode(await http.request_completed)
	http.queue_free()
	if result.has("error"):
		problem = "Сервис занят предыдущей репликой. Повторите после её завершения." if "busy" in str(result.error) else str(result.error)
		checking=false
		refreshed.emit()
		return
	model = str(result.model)
	used = int(result.used)
	available = result.plan and not result.paused and result.model != null
	checking=false
	problem = "" if available else "Проверьте доступ и лимит ChatGPT"
	refreshed.emit()

func submit(body: Dictionary) -> void:
	if current != null: return
	turn_id = body.id
	current = request("turn",body)
	if current == null:
		completed.emit(turn_id,{"error":"Нет связи. Проверьте подключение в меню."})
		return
	var http := current
	var reply = await http.request_completed
	if current != http: return
	current = null
	http.queue_free()
	var result := decode(reply)
	if result.has("error"):
		var reason=str(result.error)
		if "usage_limit" in reason or "429" in reason or "paused" in reason:
			available=false
			problem="Лимит или пауза ChatGPT. Проверьте использование плана."
			result.error=problem
		elif "401" in reason or "403" in reason or "invalid_grant" in reason:
			available=false
			problem="Потерян доступ ChatGPT. Проверьте подключение."
			result.error=problem
		elif "busy" in reason: result.error="Предыдущий запрос ещё завершается"
		elif "Timeout" in reason or "URLError" in reason: result.error="Нет связи с моделью"
		elif "response." in reason or "invalid" in reason: result.error="Сервис вернул неполный или неверный ответ"
	else:
		if result.get("id") != body.id or result.get("model") != model or not result.get("meaning") is Dictionary:
			result = {"error":"Не совпадает сеанс или модель. Обновите подключение."}
		else:
			used = int(result.used)
	completed.emit(body.id,result)

func cancel() -> void:
	if current == null: return
	current.cancel_request()
	current.queue_free()
	current = null
	var http := request("cancel", {"id":turn_id})
	if http: http.request_completed.connect(func(_r,_code,_headers,_body): http.queue_free())
