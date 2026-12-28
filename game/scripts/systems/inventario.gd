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
	_ordem_mochila.clear()
	_ordem_celeiro.clear()
	for k in chaves:
		emit_signal("mudou", k, 0)

# --- Capacidade de armazenamento da vila ---
# Coleta vira drop fisico no chao e so entra na mochila ao pegar
# (auto-coleta ou [E]); ninguem entrega direto na HUD. A capacidade
# limita só a renda automática
# (entrega de Guardião e produção): Tronco-Celeiro/Baú aumentam.
const CAPACIDADE_BASE := 200
const _CONTADORES := ["comida_convertida", "robo_montado", "missao_indice",
	"missao_ativa", "npc_mercador_trocas", "fada_coletas", "falou_ancia",
	"chefe_final_derrotado", "flechas_buff", "sombras_derrotadas",
	"comida_colhida", "criaturas_alimentadas", "adubo_aplicado"]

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
		if chave in _EQUIPAMENTOS or chave in _CONTADORES or chave.begins_with("npc_") or chave.begins_with("equip_") or chave.begins_with("desafio_") or chave.begins_with("tec_") or chave.begins_with("hab_") or chave.begins_with("emblema_") or chave.begins_with("reliquia_"):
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
# Mao inicial pequena: apenas 5 slots. Demais slots vem de upgrades:
# mochilas craftaveis (Fibra +2, Couro de Casca +3, Viajante +5),
# tecnologia Cartografia +2 e no Raiz I da Arvore +2. Celeiro/Bau
# sao armazenamento da vila e NAO ampliam a mochila. Item novo sem
# slot nao entra (fica no chao, aviso "Mochila cheia"); tipo que ja
# esta empilha. Upgrades moram no inventario = save/Novo jogo.
const SLOTS_MOCHILA_BASE := 5
const UPGRADES_MOCHILA := {
	"mochila_fibra": {"nome": "Mochila de Fibra", "bonus": 2,
		"custo": {"fibra": 6, "wood": 4}, "requer": "",
		"descricao": "Trancada com fibra da Clareira: +2 slots (5 -> 7)."},
	"mochila_couro_casca": {"nome": "Mochila de Couro de Casca", "bonus": 3,
		"custo": {"couro_casca": 4, "fibra": 4, "tabua": 2}, "requer": "oficina",
		"descricao": "Couro de casca costurado na Oficina: +3 slots."},
	"mochila_viajante": {"nome": "Mochila do Viajante", "bonus": 5,
		"custo": {"couro_casca": 6, "cristal": 2, "essencia": 10}, "requer": "oficina",
		"descricao": "Mochila grande de explorador: +5 slots."},
}
const _NAO_MOCHILA := ["machadinha", "picareta", "espada", "auto_coleta_desligada",
	"chefe_derrotado", "encomenda_ativa", "encomenda_prazo", "encomenda_indice"]

func eh_item_mochila(item_id: String) -> bool:
	if item_id in _EQUIPAMENTOS or item_id in _CONTADORES or item_id in _NAO_MOCHILA:
		return false
	for prefixo in ["tec_", "hab_", "equip_", "npc_", "missao_", "mochila_", "desafio_", "emblema_", "reliquia_", "skin_luma_", "luma_slot_"]:
		if item_id.begins_with(prefixo):
			return false
	return true

func tem_upgrade_mochila(upgrade_id: String) -> bool:
	return consultar(upgrade_id) > 0

func nome_mochila() -> String:
	var nome = "Mochila inicial"
	for upgrade_id in UPGRADES_MOCHILA.keys():
		if tem_upgrade_mochila(upgrade_id):
			nome = str(UPGRADES_MOCHILA[upgrade_id]["nome"])
	return nome

func pode_comprar_upgrade_mochila(upgrade_id: String) -> bool:
	if not UPGRADES_MOCHILA.has(upgrade_id) or tem_upgrade_mochila(upgrade_id):
		return false
	var def = UPGRADES_MOCHILA[upgrade_id]
	var requer = str(def.get("requer", ""))
	if requer != "":
		var main = get_tree().get_root().find_child("Main", true, false)
		var construcao = main.get_node_or_null("ConstrucaoSystem") if main else null
		if not construcao or not construcao.tem_construcao(requer):
			return false
	for res_id in def["custo"].keys():
		if consultar(res_id) < int(def["custo"][res_id]):
			return false
	return true

func comprar_upgrade_mochila(upgrade_id: String) -> bool:
	if not pode_comprar_upgrade_mochila(upgrade_id):
		return false
	var def = UPGRADES_MOCHILA[upgrade_id]
	for res_id in def["custo"].keys():
		remover(res_id, int(def["custo"][res_id]))
	adicionar(upgrade_id, 1)
	return true

## Capacidade REAL da mochila: base 5 + somente upgrades reais
## (mochilas, Cartografia, Raiz I). Celeiro/Bau NAO somam aqui.
## Save antigo da era dos 10 slots pode ter mais tipos ocupados do
## que a capacidade nova: os itens sao PRESERVADOS (nada e apagado),
## a barra exibe os slots ocupados e tipo novo so entra quando o
## ocupado cair abaixo da capacidade real.
func detalhe_slots_mochila() -> Dictionary:
	var partes: Array[String] = ["base " + str(SLOTS_MOCHILA_BASE)]
	var total = SLOTS_MOCHILA_BASE
	for upgrade_id in UPGRADES_MOCHILA.keys():
		if tem_upgrade_mochila(upgrade_id):
			var bonus = int(UPGRADES_MOCHILA[upgrade_id]["bonus"])
			total += bonus
			partes.append(str(UPGRADES_MOCHILA[upgrade_id]["nome"]) + " +" + str(bonus))
	var main = get_tree().get_root().find_child("Main", true, false) if get_tree() else null
	if main:
		var tec = main.get_node_or_null("TecnologiaSystem")
		if tec and tec.pesquisada("cartografia"):
			total += 2
			partes.append("Cartografia +2")
		var hab = main.get_node_or_null("HabilidadesSystem")
		if hab and hab.tem("raiz1"):
			total += 2
			partes.append("Raiz I +2")
		if hab and hab.tem("raiz6"):
			total += 2
			partes.append("Mochila de Raiz +2")
	var ocupados = tipos_na_mochila().size()
	return {"base": SLOTS_MOCHILA_BASE, "total": total,
		"ocupados": ocupados, "exibidos": maxi(total, ocupados),
		"acima_da_capacidade": ocupados > total,
		"texto": " + ".join(partes) + " = " + str(total)}

func slots_mochila() -> int:
	return int(detalhe_slots_mochila()["total"])

## Slots desenhados na barra: capacidade real, ou os ocupados de um
## save antigo acima dela (para nenhum item ficar invisivel).
func slots_mochila_exibidos() -> int:
	return int(detalhe_slots_mochila()["exibidos"])

## Ordem dos slots (arrastar-e-soltar troca de posicao de verdade e
## o save guarda a ordem). Tipo fora da ordem entra no fim, ordenado.
var _ordem_mochila: Array = []
var _ordem_celeiro: Array = []

func _tipos_ordenados(presentes: Array, ordem: Array) -> Array:
	var tipos: Array = []
	for tipo in ordem:
		if str(tipo) in presentes and str(tipo) not in tipos:
			tipos.append(str(tipo))
	var resto: Array = []
	for tipo in presentes:
		if str(tipo) not in tipos:
			resto.append(str(tipo))
	resto.sort()
	tipos.append_array(resto)
	return tipos

func tipos_na_mochila() -> Array:
	var presentes: Array = []
	for chave in _itens.keys():
		if eh_item_mochila(str(chave)) and int(_itens[chave]) > 0:
			presentes.append(str(chave))
	return _tipos_ordenados(presentes, _ordem_mochila)

## Move o tipo para o indice de slot pedido (troca visual real).
func mover_na_mochila(item_id: String, indice_destino: int) -> void:
	_ordem_mochila = tipos_na_mochila()
	_ordem_mochila.erase(item_id)
	_ordem_mochila.insert(clampi(indice_destino, 0, _ordem_mochila.size()), item_id)
	emit_signal("mudou", item_id, consultar(item_id))

func definir_ordem_mochila(ordem: Array) -> void:
	_ordem_mochila = ordem.duplicate()

func mover_no_celeiro(item_id: String, indice_destino: int) -> void:
	_ordem_celeiro = tipos_no_celeiro()
	_ordem_celeiro.erase(item_id)
	_ordem_celeiro.insert(clampi(indice_destino, 0, _ordem_celeiro.size()), item_id)
	emit_signal("mudou", item_id, consultar(item_id))

func definir_ordem_celeiro(ordem: Array) -> void:
	_ordem_celeiro = ordem.duplicate()

## Tirar/guardar direto (mao do arrastar-e-soltar), sem virar drop.
func remover_celeiro(item_id: String, qtd: int) -> bool:
	qtd = mini(qtd, consultar_celeiro(item_id))
	if qtd <= 0:
		return false
	_celeiro[item_id] = consultar_celeiro(item_id) - qtd
	if int(_celeiro[item_id]) <= 0:
		_celeiro.erase(item_id)
	emit_signal("mudou", item_id, consultar(item_id))
	return true

func adicionar_celeiro(item_id: String, qtd: int) -> bool:
	if qtd <= 0 or not pode_guardar_celeiro(item_id):
		return false
	_celeiro[item_id] = consultar_celeiro(item_id) + qtd
	emit_signal("mudou", item_id, consultar(item_id))
	return true

func pode_pegar(item_id: String) -> bool:
	if not eh_item_mochila(item_id) or consultar(item_id) > 0:
		return true
	return tipos_na_mochila().size() < slots_mochila()

## Coleta do Espirito/Luma/drop: respeita os slots da mochila.
func pegar(item_id: String, qtd: int) -> bool:
	if not pode_pegar(item_id):
		emit_signal("mochila_cheia", item_id)
		return false
	if item_id in _EQUIPAMENTOS:
		adicionar("equip_" + item_id, qtd)
	else:
		adicionar(item_id, qtd)
	var sons_pegar = get_node_or_null("/root/Main/SonsSystem")
	if sons_pegar:
		sons_pegar.tocar("pegar")
	return true

## Drop de verdade: item fisico no chao com icone e nome ao chegar
## perto. Auto-coleta ligada pega ao encostar (respeitando a
## mochila); desligada, so pega com [E]. Nao some sozinho.
func dropar_no_chao(item_id: String, qtd: int, pos: Vector2, reservado_para: Node = null, origem: String = ""):
	if qtd <= 0:
		return null
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return null
	var item = preload("res://scripts/core/item_chao.gd").new()
	item.item_id = item_id
	item.quantidade = qtd
	item.origem = origem
	item.reservado_para = reservado_para
	item.global_position = pos + Vector2(randf_range(-18, 18), randf_range(10, 28))
	main.add_child(item)
	var sons_drop = main.get_node_or_null("SonsSystem")
	if sons_drop:
		sons_drop.tocar("drop")
	return item

## Compat: drop sempre nasce no chao (nunca entra direto).
const _EQUIPAMENTOS := ["arco", "cajado", "armadura_madeira",
	"armadura_ferro", "armadura_cristal", "amuleto_essencia",
	"escudo_casca", "botas_fibra", "capa_folhas", "anel_ambar", "tocha_mao"]

## Regra do Nicolas: TODO item obtido no mundo nasce drop fisico no
## chao antes de entrar na mochila/estoque. Recompensa/craft/compra/
## evento usam isto: cai aos pes do Espirito (ou na posicao dada) e
## so entra ao pegar (auto-coleta, [E], Luma ou Guardiao).
func dropar_recompensa(item_id: String, qtd: int, origem: String = "recompensa", pos: Vector2 = Vector2.INF) -> void:
	if qtd <= 0:
		return
	var destino = pos
	if destino == Vector2.INF:
		var main = get_parent()
		var player = main.get_node_or_null("Player") if main else null
		destino = (player.global_position + Vector2(randf_range(-46.0, 46.0), 44.0)) if player else Vector2(1920, 1980)
	dropar_no_chao(item_id, qtd, destino, null, origem)

func pegar_ou_chao(item_id: String, qtd: int, pos: Vector2, origem: String = "") -> bool:
	dropar_no_chao(item_id, qtd, pos, null, origem)
	return false

## Jogar fora do slot selecionado: sai da mochila e cai no chao
## perto do Espirito, pegavel de novo respeitando a mochila.
func jogar_fora(item_id: String, qtd: int, pos: Vector2) -> bool:
	qtd = mini(qtd, consultar(item_id))
	if qtd <= 0 or not remover(item_id, qtd):
		return false
	dropar_no_chao(item_id, qtd, pos, null, "jogador")
	return true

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
	var presentes: Array = []
	for chave in _celeiro.keys():
		if int(_celeiro[chave]) > 0:
			presentes.append(str(chave))
	return _tipos_ordenados(presentes, _ordem_celeiro)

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
	# Sai do Celeiro como drop fisico aos pes do Espirito.
	dropar_recompensa(item_id, qtd, "celeiro")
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
