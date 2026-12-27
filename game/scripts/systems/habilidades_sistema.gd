extends Node
class_name HabilidadesSystem

## Arvore do Espirito: Raiz, Chama e Vento. Moeda Essencia/Cristal
## (e recursos das ilhas). Bifurcacao fecha o outro lado. Estado no
## inventario (hab_<id>) = save guarda, Novo jogo zera.

signal aviso_exibido(mensagem: String)

const IDS := ["raiz1", "raiz2a", "raiz2b", "raiz3", "chama1", "chama2a", "chama2b", "chama3", "vento1", "vento2a", "vento2b", "vento3"]

var definicoes: Dictionary = {}
var _inventario

func _init() -> void:
	_carregar_definicoes()

func _carregar_definicoes() -> void:
	if not definicoes.is_empty():
		return
	for id_hab in IDS:
		var def = load("res://scripts/data/hab_" + id_hab + ".tres")
		if def:
			definicoes[id_hab] = def

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	call_deferred("_aplicar_efeitos")

func tem(id_hab: String) -> bool:
	return _inventario != null and _inventario.consultar("hab_" + id_hab) > 0

func _requisito_ok(def) -> bool:
	if def.requisito == "":
		return true
	if def.linha == 2:
		# Topo do ramo: qualquer lado da bifurcacao serve.
		return tem(def.ramo + "2a") or tem(def.ramo + "2b")
	return tem(def.requisito)

func pode_comprar(id_hab: String) -> bool:
	if not definicoes.has(id_hab) or tem(id_hab):
		return false
	var def = definicoes[id_hab]
	if def.exclui != "" and tem(def.exclui):
		return false
	if not _requisito_ok(def):
		return false
	if not _inventario:
		return false
	var xp_sys = get_node_or_null("/root/Main/XpSystem")
	if xp_sys and not xp_sys.tem_ponto():
		return false
	for res_id in def.custo.keys():
		if _inventario.consultar(res_id) < int(def.custo[res_id]):
			return false
	return true

func comprar(id_hab: String) -> bool:
	if not pode_comprar(id_hab):
		var def = definicoes.get(id_hab)
		emit_signal("aviso_exibido", "Nao da para aprender " + (def.nome if def else id_hab) + " ainda")
		return false
	var def = definicoes[id_hab]
	for res_id in def.custo.keys():
		_inventario.remover(res_id, int(def.custo[res_id]))
	var xp_sys2 = get_node_or_null("/root/Main/XpSystem")
	if xp_sys2:
		xp_sys2.consumir_ponto()
	_inventario.adicionar("hab_" + id_hab, 1)
	_aplicar_efeitos()
	emit_signal("aviso_exibido", "Habilidade aprendida: " + def.nome + "!")
	return true

func _aplicar_efeitos() -> void:
	var main = get_parent()
	if not main:
		return
	var player = main.get_node_or_null("Player")
	if player:
		var nova_vida_max = 100 + (50 if tem("chama2a") else 0) + (10 if _inventario and _inventario.consultar("emblema_primeira_chama") > 0 else 0)
		if player.vida_maxima != nova_vida_max:
			player.vida += nova_vida_max - player.vida_maxima
			player.vida_maxima = nova_vida_max

## Bonus numerico claro de cada no da Arvore do Espirito.
func bonus_texto(id_hab: String) -> String:
	match id_hab:
		"raiz1": return "Guardioes +20% de velocidade; mochila +2 slots"
		"raiz2a": return "Guardioes bebem Essencia com intervalo 2x maior"
		"raiz2b": return "Colheita da Horta 2x Comida"
		"raiz3": return "Raio de Folego da base 2x maior"
		"chama1": return "Golpes do Espirito +10 de dano"
		"chama2a": return "Vida maxima +50 (100 -> 150)"
		"chama2b": return "Golpe espalha 50% do dano em sombras a ate 100px"
		"chama3": return "Sombra derrotada dropa +2 Essencia"
		"vento1": return "Folego maximo +50"
		"vento2a": return "Espirito +25% de velocidade"
		"vento2b": return "Pesca em 0.5s em vez de 3s"
		"vento3": return "Folego drena 50% mais devagar longe da base"
	return ""
