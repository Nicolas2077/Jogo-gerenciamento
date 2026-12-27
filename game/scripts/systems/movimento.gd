extends Node
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

signal chegou(alvo: Node2D)
signal travado(alvo: Node2D)

const STUCK_TIME: float = 2.0
const STUCK_THRESHOLD: float = 5.0
const SEPARATION_RADIUS: float = 40.0
const SEPARATION_STRENGTH: float = 0.6
const TURN_SPEED: float = 8.0

var _targets: Dictionary = {}
var _moving_nodes: Array[Node2D] = []

func ir_para(alvo: Node2D, destino: Vector2, modo: int = 0) -> void:
	if not is_instance_valid(alvo):
		return
	
	var rota: Array[Vector2] = [destino]
	if is_inside_tree():
		var main = get_tree().get_root().find_child("Main", true, false)
		rota = IlhaSystemScript.rota_com_pontes(alvo.global_position, destino, IlhaSystemScript.pontes_estado(main))
	var data: Dictionary = {
		"destino": rota[0] if rota.size() > 0 else destino,
		"rota": rota,
		"modo": modo,
		"last_pos": alvo.global_position,
		"stuck_timer": 0.0,
		"chegou_emitido": false
	}
	_targets[alvo] = data
	
	if alvo not in _moving_nodes:
		_moving_nodes.append(alvo)

func parar(alvo: Node2D) -> void:
	if is_instance_valid(alvo) and alvo is CharacterBody2D:
		alvo.velocity = alvo.velocity * 0.35
	if alvo in _targets:
		_targets.erase(alvo)
		_moving_nodes.erase(alvo)

func _physics_process(delta: float) -> void:
	for alvo in _moving_nodes:
		if not is_instance_valid(alvo):
			_targets.erase(alvo)
			continue

		var data = _targets[alvo]
		var destino = data["destino"]
		var dist = alvo.global_position.distance_to(destino)

		if dist < 30.0:
			var rota_restante: Array = data.get("rota", [])
			if rota_restante.size() > 1:
				rota_restante.pop_front()
				data["rota"] = rota_restante
				data["destino"] = rota_restante[0]
				data["stuck_timer"] = 0.0
				data["last_pos"] = alvo.global_position
				continue
			if not data["chegou_emitido"]:
				data["chegou_emitido"] = true
				emit_signal("chegou", alvo)
			parar(alvo)
			continue

		var direcao = (destino - alvo.global_position).normalized()

		var separation = _calcular_separacao(alvo)
		direcao = (direcao + separation).normalized()

		var speed = _get_speed(alvo)
		# Chegada desacelera e velocidade interpola: sem jitter nem tranco.
		var fator_chegada = clampf(dist / 110.0, 0.35, 1.0)
		alvo.velocity = alvo.velocity.move_toward(direcao * speed * fator_chegada, 1300.0 * delta)
		alvo.move_and_slide()

		_virar_suave(alvo, direcao, delta)

		_verificar_travado(alvo, data, delta)

func _get_speed(alvo: Node2D) -> float:
	if alvo.has_method("get_speed"):
		return alvo.get_speed()
	elif alvo is CharacterBody2D and alvo.has_meta("speed"):
		return alvo.get_meta("speed")
	else:
		return 300.0

func _calcular_separacao(alvo: Node2D) -> Vector2:
	var sep = Vector2.ZERO
	var count = 0
	
	for outro in _moving_nodes:
		if outro == alvo or not is_instance_valid(outro):
			continue
		
		var diff = alvo.global_position - outro.global_position
		var dist = diff.length()
		
		if dist > 0.0 and dist < SEPARATION_RADIUS:
			sep += diff.normalized() * (SEPARATION_RADIUS - dist)
			count += 1
	
	if count > 0:
		return ((sep / count) / SEPARATION_RADIUS) * SEPARATION_STRENGTH
	return Vector2.ZERO

func _virar_suave(alvo: Node2D, direcao: Vector2, delta: float) -> void:
	# Personagem sempre em pe: nunca girar o corpo, so espelhar o visual
	alvo.rotation = 0.0
	if absf(direcao.x) > 0.1:
		var visual = alvo.get_node_or_null("CharacterVisual")
		if visual:
			visual.scale.x = -1.0 if direcao.x < 0.0 else 1.0

func _verificar_travado(alvo: Node2D, data: Dictionary, delta: float) -> void:
	var dist_moved = alvo.global_position.distance_to(data["last_pos"])
	
	if dist_moved < STUCK_THRESHOLD:
		data["stuck_timer"] += delta
		if data["stuck_timer"] >= STUCK_TIME:
			# Travou num obstaculo (arvore/pedra no caminho): desvia
			# de lado e continua a rota, em vez de desistir.
			var tentativas = int(data.get("desvios", 0))
			if tentativas < 4 and _get_speed(alvo) > 0.0:
				data["desvios"] = tentativas + 1
				var destino_atual: Vector2 = data["destino"]
				var dir = (destino_atual - alvo.global_position).normalized()
				var lado_desvio = 1.0 if tentativas % 2 == 0 else -1.0
				var desvio = alvo.global_position + dir.orthogonal() * 84.0 * lado_desvio + dir * 30.0
				var rota_atual: Array = data.get("rota", [])
				rota_atual.push_front(desvio)
				data["rota"] = rota_atual
				data["destino"] = desvio
				data["stuck_timer"] = 0.0
				data["last_pos"] = alvo.global_position
			else:
				emit_signal("travado", alvo)
				parar(alvo)
	else:
		data["stuck_timer"] = 0.0
		data["last_pos"] = alvo.global_position
