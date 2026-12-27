extends Node
class_name InventarioSystem

signal mudou(item_id: String, quantidade_atual: int)
signal mochila_cheia(item_id: String)

var _itens: Dictionary = {}

func adicionar(item_id: String, qtd: int) -> void:
	if qtd <= 0:
		return
	if not _itens.has(item_id):
		_itens[item_id] = 0
	_itens[item_id] += qtd
	emit_signal("mudou", item_id, _itens[item_id])

func remover(item_id: String, qtd: int) -> bool:
	if qtd <= 0:
		return true
	if not _itens.has(item_id) or _itens[item_id] < qtd:
		return false
	_itens[item_id] -= qtd
	if _itens[item_id] <= 0:
		_itens.erase(item_id)
		emit_signal("mudou", item_id, 0)
	else:
		emit_signal("mudou", item_id, _itens[item_id])
	return true

func consultar(item_id: String) -> int:
	return _itens.get(item_id, 0)

func limpar() -> void:
	var chaves = _itens.keys()
	_itens.clear()
	_celeiro.clear()
	for k in chaves:
		emit_signal("mudou", k, 0)

# --- Capacidade de armazenamento da vila ---
# O Espírito (e a Luma) coletam direto para a HUD, sem limite e sem
# entregar no Celeiro. A capacidade limita só a renda automática
# (entrega de Guardião e produção): Tronco-Celeiro/Baú aumentam.
const CAPACIDADE_BASE := 200
const _CONTADORES := ["comida_convertida", "robo_montado", "missao_indice",
	"missao_ativa", "npc_mercador_trocas", "fada_coletas", "falou_ancia",
	"chefe_final_derrotado", "flechas_buff"]

func capacidade() -> int:
	var total = CAPACIDADE_BASE
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		var construcao = main.get_node_or_null("ConstrucaoSystem")
		if construcao:
			for c in main.get_children():
				if c.get("building_id") != null and not c.is_queued_for_deletion():
					var def = construcao.building_definitions.get(c.building_id)
					if def and def.get("bonus_capacidade") != null:
						total += int(def.bonus_capacidade)
	return total

func armazenamento_usado() -> int:
	var total = 0
	for chave in _itens.keys():
		if chave in _CONTADORES or chave.begins_with("npc_") or chave.begins_with("equip_"):
			continue
		total += int(_itens[chave])
	return total

## Renda automática (Guardião/produção): respeita a capacidade.
## Retorna quanto entrou de verdade.
func adicionar_automatico(item_id: String, qtd: int) -> int:
	if qtd <= 0:
		return 0
	var espaco = capacidade() - armazenamento_usado()
	var entra = mini(qtd, maxi(espaco, 0))
	if entra > 0:
		adicionar(item_id, entra)
	return entra

# --- Mochila: slots limitados por TIPO de item coletavel ---
# A barra de baixo mostra os tipos na mochila. Item novo sem slot
# nao entra (fica no chao, aviso "Mochila cheia"); tipo que ja esta
# empilha. Amplia: Celeiro +2, Bau Grande +4, Cartografia +2,
# no Raiz I da Arvore +2. Save guarda os itens, entao guarda a
# mochila sem duplicar; auto-coleta desligada tambem vai no save.
const SLOTS_MOCHILA_BASE := 10
const _NAO_MOCHILA := ["machadinha", "picareta", "espada", "auto_coleta_desligada",
	"chefe_derrotado", "encomenda_ativa", "encomenda_prazo", "encomenda_indice"]

func eh_item_mochila(item_id: String) -> bool:
	if item_id in _CONTADORES or item_id in _NAO_MOCHILA:
		return false
	for prefixo in ["tec_", "hab_", "equip_", "npc_", "missao_"]:
		if item_id.begins_with(prefixo):
			return false
	return true

func slots_mochila() -> int:
	var total = SLOTS_MOCHILA_BASE
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		for c in main.get_children():
			if c.get("building_id") == "deposito" and not c.is_queued_for_deletion():
				total += 2
			elif c.get("building_id") == "bau_grande" and not c.is_queued_for_deletion():
				total += 4
		var tec = main.get_node_or_null("TecnologiaSystem")
		if tec and tec.pesquisada("cartografia"):
			total += 2
		var hab = main.get_node_or_null("HabilidadesSystem")
		if hab and hab.tem("raiz1"):
			total += 2
	return total

func tipos_na_mochila() -> Array:
	var tipos: Array = []
	for chave in _itens.keys():
		if eh_item_mochila(str(chave)) and int(_itens[chave]) > 0:
			tipos.append(str(chave))
	tipos.sort()
	return tipos

func pode_pegar(item_id: String) -> bool:
	if not eh_item_mochila(item_id) or consultar(item_id) > 0:
		return true
	return tipos_na_mochila().size() < slots_mochila()

## Coleta do Espirito/Luma/drop: respeita os slots da mochila.
func pegar(item_id: String, qtd: int) -> bool:
	if not pode_pegar(item_id):
		emit_signal("mochila_cheia", item_id)
		return false
	adicionar(item_id, qtd)
	return true

## Drop: entra na mochila ou fica no chao esperando espaco.
func pegar_ou_chao(item_id: String, qtd: int, pos: Vector2) -> bool:
	if pegar(item_id, qtd):
		return true
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		var item = preload("res://scripts/core/item_chao.gd").new()
		item.item_id = item_id
		item.quantidade = qtd
		item.global_position = pos + Vector2(randf_range(-24, 24), randf_range(8, 30))
		main.add_child(item)
	return false

func auto_coleta() -> bool:
	return consultar("auto_coleta_desligada") <= 0

func alternar_auto_coleta() -> bool:
	if auto_coleta():
		adicionar("auto_coleta_desligada", 1)
	else:
		remover("auto_coleta_desligada", 1)
	return auto_coleta()

# --- Tronco-Celeiro: slots limitados por TIPO guardado ---
# Cada Celeiro da 8 slots, Bau Grande +6. Guardar tira da mochila,
# retirar devolve para a mochila (respeitando os slots dela).
# Guardiao entrega no Celeiro se ele existir; cheio de tipo novo,
# ele segura o item e avisa, sem perder nada.
var _celeiro: Dictionary = {}

func slots_celeiro() -> int:
	var total = 0
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		for c in main.get_children():
			if c.is_queued_for_deletion():
				continue
			if c.get("building_id") == "deposito":
				total += 8
			elif c.get("building_id") == "bau_grande":
				total += 6
	return total

func tem_celeiro() -> bool:
	return slots_celeiro() > 0

func tipos_no_celeiro() -> Array:
	var tipos: Array = []
	for chave in _celeiro.keys():
		if int(_celeiro[chave]) > 0:
			tipos.append(str(chave))
	tipos.sort()
	return tipos

func consultar_celeiro(item_id: String) -> int:
	return int(_celeiro.get(item_id, 0))

func pode_guardar_celeiro(item_id: String) -> bool:
	if not eh_item_mochila(item_id) or consultar_celeiro(item_id) > 0:
		return tem_celeiro()
	return tipos_no_celeiro().size() < slots_celeiro()

func guardar_no_celeiro(item_id: String, qtd: int) -> bool:
	qtd = mini(qtd, consultar(item_id))
	if qtd <= 0 or not pode_guardar_celeiro(item_id):
		if qtd > 0:
			emit_signal("mochila_cheia", item_id)
		return false
	remover(item_id, qtd)
	_celeiro[item_id] = consultar_celeiro(item_id) + qtd
	emit_signal("mudou", item_id, consultar(item_id))
	return true

func retirar_do_celeiro(item_id: String, qtd: int) -> bool:
	qtd = mini(qtd, consultar_celeiro(item_id))
	if qtd <= 0 or not pode_pegar(item_id):
		if qtd > 0:
			emit_signal("mochila_cheia", item_id)
		return false
	_celeiro[item_id] = consultar_celeiro(item_id) - qtd
	if int(_celeiro[item_id]) <= 0:
		_celeiro.erase(item_id)
	adicionar(item_id, qtd)
	return true

## Entrega do Guardiao: no Celeiro se existir (slots por tipo),
## senao na capacidade geral. Retorna quanto entrou (0 = segurar).
func entregar_guardiao(item_id: String, qtd: int) -> int:
	if tem_celeiro() and eh_item_mochila(item_id):
		if not pode_guardar_celeiro(item_id):
			emit_signal("mochila_cheia", item_id)
			return 0
		_celeiro[item_id] = consultar_celeiro(item_id) + qtd
		emit_signal("mudou", item_id, consultar(item_id))
		return qtd
	return adicionar_automatico(item_id, qtd)
