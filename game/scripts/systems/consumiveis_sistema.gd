extends Node
class_name ConsumiveisSystem

## Mochila do Espirito: pocoes, sopa, bolo e flechas de cristal.
## Craft na Fogueira/Laboratorio/Atelie (dados .tres), usar aplica
## o efeito na hora. Estado no inventario = save/Novo jogo.

signal aviso_exibido(mensagem: String)

const IDS := ["pocao_folego", "pocao_vida", "sopa_cogumelo", "bolo_mel", "flechas_cristal"]

var definicoes: Dictionary = {}
var _inventario

func _init() -> void:
	for id_consumivel in IDS:
		var def = load("res://scripts/data/consumivel_" + id_consumivel + ".tres")
		if def:
			definicoes[id_consumivel] = def

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")

func quantidade(id_consumivel: String) -> int:
	return _inventario.consultar(id_consumivel) if _inventario else 0

func _tem_construcao(building_id: String) -> bool:
	if building_id == "":
		return true
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	return construcao != null and construcao.tem_construcao(building_id)

func nome_construcao(building_id: String) -> String:
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	if construcao and construcao.building_definitions.has(building_id):
		return construcao.building_definitions[building_id].nome
	return building_id

func pode_craftar(id_consumivel: String) -> bool:
	if not definicoes.has(id_consumivel) or not _inventario:
		return false
	var def = definicoes[id_consumivel]
	if not _tem_construcao(def.requer_construcao):
		return false
	for res_id in def.custo.keys():
		if _inventario.consultar(res_id) < int(def.custo[res_id]):
			return false
	return true

func craftar(id_consumivel: String) -> bool:
	if not definicoes.has(id_consumivel):
		return false
	var def = definicoes[id_consumivel]
	if not _tem_construcao(def.requer_construcao):
		emit_signal("aviso_exibido", def.nome + " precisa de: " + nome_construcao(def.requer_construcao))
		return false
	if not pode_craftar(id_consumivel):
		emit_signal("aviso_exibido", "Faltam ingredientes para " + def.nome)
		return false
	for res_id in def.custo.keys():
		_inventario.remover(res_id, int(def.custo[res_id]))
	_inventario.dropar_recompensa(id_consumivel, 1, "craft")
	emit_signal("aviso_exibido", "Preparou 1 " + def.nome + " (Mochila)!")
	return true

func usar(id_consumivel: String) -> bool:
	if not definicoes.has(id_consumivel) or quantidade(id_consumivel) <= 0:
		return false
	var def = definicoes[id_consumivel]
	var main = get_parent()
	var player = main.get_node_or_null("Player") if main else null
	if not player:
		return false
	_inventario.remover(id_consumivel, 1)
	var multiplicador = 1.0
	var tec = main.get_node_or_null("TecnologiaSystem")
	if tec and tec.pesquisada("herbalismo"):
		multiplicador = 1.5
	if def.cura_vida > 0:
		player.vida = mini(player.vida + int(round(def.cura_vida * multiplicador)), player.vida_maxima)
	if def.recarga_folego > 0:
		player.folego = minf(player.folego + def.recarga_folego * multiplicador, player.folego_maximo())
	if def.ganha_essencia > 0:
		_inventario.dropar_recompensa("essencia", def.ganha_essencia, "consumivel")
	if def.buff_dano_tiros > 0:
		_inventario.adicionar("flechas_buff", def.buff_dano_tiros)
	emit_signal("aviso_exibido", "Usou " + def.nome + ": " + def.efeito)
	return true
