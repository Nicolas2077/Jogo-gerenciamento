extends Node2D

## Tronco Flutuante de Essencia: carrinho de transporte da vila.
## Carrega carga de uma Estacao do Tronco Flutuante ate outra
## (inclusive em outra ilha, seguindo a rota das pontes), deposita
## no estoque da estacao de destino e volta vazio. Sem class_name.

const MaquinaEstados = preload("res://scripts/systems/maquina_estados.gd")
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

var carga: Dictionary = {}
var origem = null
var destino = null
var velocidade: float = 170.0
var maquina = MaquinaEstados.new("esperando")
var _rota: Array = []
var _voltando: bool = false
var _tempo: float = 0.0

func estado_atual() -> String:
	return maquina.atual

func carga_total() -> int:
	var total = 0
	for item_id in carga.keys():
		total += int(carga[item_id])
	return total

func iniciar(estacao_origem, estacao_destino, carga_inicial: Dictionary) -> void:
	origem = estacao_origem
	destino = estacao_destino
	carga = carga_inicial.duplicate()
	_voltando = false
	global_position = estacao_origem.global_position + Vector2(0, 64)
	_montar_rota(estacao_destino.global_position + Vector2(0, 64))
	maquina.definir("carregando")

func _montar_rota(alvo: Vector2) -> void:
	var main = get_parent()
	_rota = IlhaSystemScript.rota_com_pontes(global_position, alvo, IlhaSystemScript.pontes_estado(main))

func _process(delta: float) -> void:
	_tempo += delta
	maquina.avancar(delta)
	if _rota.is_empty():
		return
	var ponto: Vector2 = _rota[0]
	global_position = global_position.move_toward(ponto, velocidade * delta)
	if global_position.distance_to(ponto) < 18.0:
		_rota.pop_front()
		if _rota.is_empty():
			_chegou()
	queue_redraw()

func _chegou() -> void:
	if not _voltando:
		if is_instance_valid(destino):
			for item_id in carga.keys():
				destino.estoque[item_id] = int(destino.estoque.get(item_id, 0)) + int(carga[item_id])
		carga.clear()
		_voltando = true
		maquina.definir("voltando")
		if is_instance_valid(origem):
			_montar_rota(origem.global_position + Vector2(0, 64))
		else:
			queue_free()
	else:
		maquina.definir("esperando")
		queue_free()

func _draw() -> void:
	var bob = sin(_tempo * 3.0) * 3.0
	draw_circle(Vector2(0, 16 + bob), 30, Color(0.55, 0.9, 0.75, 0.18))
	draw_rect(Rect2(-34, -10 + bob, 68, 22), Color(0.5, 0.36, 0.2, 1))
	draw_rect(Rect2(-34, -10 + bob, 68, 6), Color(0.62, 0.46, 0.27, 1))
	draw_circle(Vector2(-34, 1 + bob), 11, Color(0.72, 0.55, 0.34, 1))
	draw_circle(Vector2(-34, 1 + bob), 5, Color(0.5, 0.36, 0.2, 1))
	draw_circle(Vector2(34, 1 + bob), 11, Color(0.72, 0.55, 0.34, 1))
	draw_circle(Vector2(34, 1 + bob), 5, Color(0.5, 0.36, 0.2, 1))
	if carga_total() > 0:
		draw_circle(Vector2(-12, -12 + bob), 9, Color(0.8, 0.62, 0.38, 1))
		draw_circle(Vector2(4, -15 + bob), 10, Color(0.6, 0.6, 0.65, 1))
		draw_circle(Vector2(18, -11 + bob), 8, Color(0.55, 0.9, 0.75, 1))
		var fonte = ThemeDB.fallback_font
		draw_string(fonte, Vector2(-10, -28 + bob), "x" + str(carga_total()),
			HORIZONTAL_ALIGNMENT_LEFT, 60, 14, Color(1, 0.97, 0.88, 1))
