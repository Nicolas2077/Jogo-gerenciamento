extends "res://scripts/core/building.gd"
class_name Producao

## Construcao viva da floresta (dados .tres mandam):
## - Producao: a cada ciclo gera recurso (Serra, Pedreira, Apiario,
##   Poco, Porto, Celeiro, Estufa, Forno, Forja, Laboratorio...).
##   Com insumo: consome e transforma; sem insumo, gera o alternativo.
## - Conversao: Fogueira/Moinho queimam Comida e liberam Essencia
##   (+Folego da chama) SOMENTE quando o jogador interage por
##   proximidade e aperta E/A. Coletar Comida nunca queima sozinha:
##   ela fica na mochila ate o jogador decidir queimar.
## - Defesa: Torre/Muralha/Tocha ferem sombras que chegam perto.

var _timer: float = 0.0
var _queima_visual: float = 0.0  # barrinha apos a queima manual
var _timer_defesa: float = 0.0
var _def = null
var _inventario = null

func _ready() -> void:
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		_inventario = main.get_node_or_null("InventarioSystem")
		var construcao = main.get_node_or_null("ConstrucaoSystem")
		if construcao and construcao.building_definitions.has(building_id):
			_def = construcao.building_definitions[building_id]

func _ritmo() -> float:
	# Metalurgia das Raizes: Forja e Forno no dobro do ritmo.
	if building_id in ["forja", "forno"]:
		var main = get_tree().get_root().find_child("Main", true, false)
		var tec = main.get_node_or_null("TecnologiaSystem") if main else null
		if tec and tec.pesquisada("metalurgia"):
			return 2.0
	var ritmo = 1.0
	var main2 = get_tree().get_root().find_child("Main", true, false) if is_inside_tree() else null
	if main2:
		for w in main2.get_tree().get_nodes_in_group("workers"):
			if str(w.get("papel")) == "construtor" and global_position.distance_to(w.global_position) < 240.0:
				ritmo += 0.5
	return ritmo

func _process(delta: float) -> void:
	if not _def or not _inventario:
		return
	if _def.producao_id != "":
		_timer += delta * _ritmo()
		if _timer >= _def.producao_intervalo:
			_timer = 0.0
			produzir_ciclo()
	# Sem conversao automatica: Comida coletada fica na mochila.
	# Queimar e so por interacao explicita na Fogueira/Moinho.
	if _queima_visual > 0.0:
		_queima_visual = maxf(_queima_visual - delta, 0.0)
	if _def.dano_defesa > 0:
		_timer_defesa += delta
		if _timer_defesa >= maxf(_def.producao_intervalo, 0.5):
			_timer_defesa = 0.0
			defender()

## Um ciclo de producao. Retorna o id gerado ("" se nada).
func produzir_ciclo() -> String:
	if not _def or not _inventario or _def.producao_id == "":
		return ""
	var resultado = _produzir_ciclo_real()
	if resultado != "":
		_inventario.adicionar("producao_" + building_id, 1)
		var sons = get_node_or_null("/root/Main/SonsSystem")
		if sons:
			sons.tocar("producao")
	return resultado

func _produzir_ciclo_real() -> String:
	if _def.consome_id != "" and _def.consome_qtd > 0:
		var no_estoque = int(estoque.get(_def.consome_id, 0))
		if _inventario.consultar(_def.consome_id) + no_estoque >= _def.consome_qtd:
			var falta = _def.consome_qtd
			var usa_estoque = mini(no_estoque, falta)
			if usa_estoque > 0:
				estoque[_def.consome_id] = no_estoque - usa_estoque
				if int(estoque[_def.consome_id]) <= 0:
					estoque.erase(_def.consome_id)
				falta -= usa_estoque
			if falta > 0:
				_inventario.remover(_def.consome_id, falta)
			_inventario.dropar_no_chao(_def.producao_id, _def.producao_qtd, global_position + Vector2(0, 56), null, "producao")
			if building_id == "altar_chama":
				_ganhar_folego(20.0)
			return _def.producao_id
		if _def.producao_alternativa_id != "":
			_inventario.dropar_no_chao(_def.producao_alternativa_id, _def.producao_qtd, global_position + Vector2(0, 56), null, "producao")
			return _def.producao_alternativa_id
		return ""
	_inventario.dropar_no_chao(_def.producao_id, _def.producao_qtd, global_position + Vector2(0, 56), null, "producao")
	return _def.producao_id

## Queima Comida e libera Essencia (+Folego). SO manual, pela
## interacao por proximidade na Fogueira/Moinho (E/A): coletar,
## entregar, auto-coleta e save/load nunca chamam isto.
## Retorna quanta Essencia saiu (0 se nao queimou).
func converter_comida(manual: bool) -> int:
	if not manual:
		return 0
	if not _def or not _inventario or _def.conversao_comida_qtd <= 0:
		return 0
	if _inventario.consultar("comida") + estoque_comida < _def.conversao_comida_qtd:
		return 0
	var falta_queima = _def.conversao_comida_qtd
	var usa_estoque_queima = mini(estoque_comida, falta_queima)
	estoque_comida -= usa_estoque_queima
	falta_queima -= usa_estoque_queima
	if falta_queima > 0:
		_inventario.remover("comida", falta_queima)
	var essencia = _def.conversao_essencia_qtd
	var main = get_tree().get_root().find_child("Main", true, false)
	var tec = main.get_node_or_null("TecnologiaSystem") if main else null
	if tec and tec.pesquisada("fogueira_viva"):
		essencia += 1
	var eventos = main.get_node_or_null("EventosSystem") if main else null
	if eventos and eventos.ativo("festival_chama"):
		essencia += 1
	_inventario.dropar_recompensa("essencia", essencia, "fogueira", global_position + Vector2(0, 64))
	_inventario.adicionar("comida_convertida", _def.conversao_comida_qtd)
	_queima_visual = 1.2
	_ganhar_folego(_def.conversao_folego)
	return essencia

func _ganhar_folego(qtd: float) -> void:
	var main = get_tree().get_root().find_child("Main", true, false)
	var player = main.get_node_or_null("Player") if main else null
	if player:
		# O calor da queima so alcanca quem esta perto da Fogueira/Moinho.
		var raio = _def.raio_folego if _def and _def.raio_folego > 0.0 else 280.0
		if global_position.distance_to(player.global_position) <= raio:
			player.folego = minf(player.folego + qtd, player.folego_maximo())

## Progresso do item sendo feito, para a barrinha sobre a construcao.
## Retorna {} se nada esta em andamento.
func progresso_item() -> Dictionary:
	if not _def or not _inventario:
		return {}
	if _def.conversao_comida_qtd > 0 and _queima_visual > 0.0:
		return {"item": "essencia", "fracao": clampf(1.0 - _queima_visual / 1.2, 0.0, 1.0)}
	if _def.producao_id != "":
		var item = _def.producao_id
		if _def.consome_id != "" and _def.consome_qtd > 0 and _inventario.consultar(_def.consome_id) + int(estoque.get(_def.consome_id, 0)) < _def.consome_qtd:
			if _def.producao_alternativa_id == "":
				return {}
			item = _def.producao_alternativa_id
		return {"item": item, "fracao": clampf(_timer / maxf(_def.producao_intervalo, 0.1), 0.0, 1.0)}
	return {}

## Torre/Muralha/Tocha: fere a sombra mais perto dentro do raio.
func defender() -> bool:
	if not _def or _def.dano_defesa <= 0:
		return false
	var melhor = null
	var menor = _def.raio_defesa
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if is_instance_valid(inimigo) and not inimigo.is_queued_for_deletion():
			var d = global_position.distance_to(inimigo.global_position)
			if d <= menor:
				menor = d
				melhor = inimigo
	if melhor:
		melhor.receber_dano(_def.dano_defesa)
		return true
	return false
