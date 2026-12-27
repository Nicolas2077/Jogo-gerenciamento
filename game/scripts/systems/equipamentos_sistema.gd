extends Node
class_name EquipamentosSystem

## Armas, armaduras, botas e amuletos do Espirito. Craft no Atelie,
## equipar troca na hora. Estado no inventario: equip_<id> (tem) e
## equipado_<tipo>_idx (indice no catalogo) = save/Novo jogo automaticos.

signal aviso_exibido(mensagem: String)

const CATALOGO := ["espada", "arco", "cajado", "armadura_madeira", "armadura_ferro", "armadura_cristal", "amuleto_essencia", "escudo_casca", "botas_fibra", "capa_folhas", "anel_ambar", "tocha_mao"]

var definicoes: Dictionary = {}
var _inventario

func _init() -> void:
	_carregar_definicoes()

func _carregar_definicoes() -> void:
	if not definicoes.is_empty():
		return
	for id_equip in CATALOGO:
		var def = load("res://scripts/data/equip_" + id_equip + ".tres")
		if def:
			definicoes[id_equip] = def

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")

func tem(id_equip: String) -> bool:
	if id_equip == "espada":
		var ferramenta = get_node_or_null("/root/Main/FerramentaSystem")
		if ferramenta and ferramenta.tem("espada"):
			return true
	return _inventario != null and _inventario.consultar("equip_" + id_equip) > 0

func equipado_id(tipo: String) -> String:
	if not _inventario:
		return ""
	var idx = _inventario.consultar("equipado_" + tipo + "_idx") - 1
	if idx < 0 or idx >= CATALOGO.size():
		return ""
	var id_equip = CATALOGO[idx]
	return id_equip if tem(id_equip) else ""

func equipado(tipo: String):
	var id_equip = equipado_id(tipo)
	return definicoes.get(id_equip) if id_equip != "" else null

func equipar(id_equip: String) -> bool:
	if not definicoes.has(id_equip) or not tem(id_equip):
		emit_signal("aviso_exibido", "Voce ainda nao tem esse equipamento (craft no Atelie dos Guardioes)")
		return false
	var def = definicoes[id_equip]
	var chave = "equipado_" + def.tipo + "_idx"
	_inventario.remover(chave, _inventario.consultar(chave))
	_inventario.adicionar(chave, CATALOGO.find(id_equip) + 1)
	emit_signal("aviso_exibido", "Equipado: " + def.nome)
	return true

func defesa_total() -> int:
	var armadura = equipado("armadura")
	return armadura.defesa if armadura else 0

func bonus_folego_total() -> float:
	var total = 0.0
	for tipo in ["arma", "armadura", "acessorio", "botas"]:
		var item = equipado(tipo)
		if item:
			total += item.bonus_folego
	return total
