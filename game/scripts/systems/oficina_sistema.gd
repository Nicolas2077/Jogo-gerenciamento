extends Node
class_name OficinaSystem
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

## Atelie dos Guardioes: transforma Tabua+Ferro em Ferramenta do
## Bosque e Coracao de Madeira, crafta equipamentos e monta
## Guardioes de Madeira (custo crescente, bebem Essencia).
## O primeiro Guardiao e conquista de progressao: o jogo comeca
## so com o Espirito; Guardiao exige Atelie + Ponte de Raizes.

signal aviso_exibido(mensagem: String)

const RECEITAS := {
	"ferramenta": {"custo": {"tabua": 2, "ferro": 1}, "tempo": 8.0, "nome": "Ferramenta do Bosque"},
	"peca_robo": {"custo": {"tabua": 3, "ferro": 2}, "tempo": 12.0, "nome": "Coracao de Madeira"},
	"arco": {"custo": {"tabua": 5, "gelo_eterno": 2, "essencia": 3}, "tempo": 10.0, "nome": "Arco do Bosque Gelado"},
	"cajado": {"custo": {"tabua": 4, "cristal": 3, "essencia_concentrada": 1}, "tempo": 14.0, "nome": "Cajado do Coracao"},
	"armadura_madeira": {"custo": {"tabua": 6, "comida": 2}, "tempo": 10.0, "nome": "Armadura de Casca"},
	"armadura_ferro": {"custo": {"ferro": 8, "tabua": 4}, "tempo": 14.0, "nome": "Armadura de Ferro do Bosque"},
	"armadura_cristal": {"custo": {"cristal": 4, "obsidiana": 4}, "tempo": 18.0, "nome": "Armadura de Cristal e Obsidiana"},
	"amuleto_essencia": {"custo": {"cristal": 2, "essencia": 10}, "tempo": 12.0, "nome": "Amuleto de Essencia"},
}

var _fila: Array[String] = []
var _receitas_equip: Dictionary = {}

func _receitas() -> Dictionary:
	if _receitas_equip.is_empty():
		for id_equip in ["escudo_casca", "botas_fibra", "capa_folhas", "anel_ambar", "tocha_mao"]:
			var def = load("res://scripts/data/equip_" + id_equip + ".tres")
			if def:
				_receitas_equip[id_equip] = {"custo": def.custo, "tempo": 10.0, "nome": def.nome}
	var todas = RECEITAS.duplicate()
	for chave in _receitas_equip.keys():
		todas[chave] = _receitas_equip[chave]
	return todas
var _timer: float = 0.0
var _inventario

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")

func tem_oficina() -> bool:
	var main = get_parent()
	if not main:
		return false
	for c in main.get_children():
		if (c.get("building_id") != null) and c.building_id == "oficina" and not c.is_queued_for_deletion():
			return true
	return false

func guardioes() -> Array:
	return get_tree().get_nodes_in_group("workers").filter(func(w): return is_instance_valid(w) and w.get("eh_robo") == true and not w.is_queued_for_deletion())

func robos() -> Array:  # nome interno antigo
	return guardioes()

func custo_guardiao() -> Dictionary:
	var def = load("res://scripts/data/robo.tres")
	var n = guardioes().size()
	var custo: Dictionary = {}
	for res_id in def.custo_base.keys():
		custo[res_id] = int(def.custo_base[res_id]) + n * int(def.custo_crescimento.get(res_id, 0))
	custo["peca_robo"] = 1 + n
	return custo

func _tem(custo: Dictionary) -> bool:
	if not _inventario:
		_inventario = get_node_or_null("/root/Main/InventarioSystem")
	if not _inventario:
		return false
	for res_id in custo.keys():
		if _inventario.consultar(res_id) < int(custo[res_id]):
			return false
	return true

func _pagar(custo: Dictionary) -> void:
	for res_id in custo.keys():
		_inventario.remover(res_id, int(custo[res_id]))

func produzir(item_id: String) -> bool:
	var receitas = _receitas()
	if not receitas.has(item_id):
		return false
	if not tem_oficina():
		emit_signal("aviso_exibido", "Construa o Atelie dos Guardioes primeiro!")
		return false
	var receita = receitas[item_id]
	if not _tem(receita["custo"]):
		emit_signal("aviso_exibido", "Faltam recursos para " + receita["nome"])
		return false
	_pagar(receita["custo"])
	_fila.append(item_id)
	emit_signal("aviso_exibido", "Atelie produzindo " + receita["nome"] + "...")
	return true

func fila_tamanho() -> int:
	return _fila.size()

func _process(delta: float) -> void:
	if _fila.is_empty():
		return
	_timer += delta
	var item_id = _fila[0]
	if _timer >= float(_receitas()[item_id]["tempo"]):
		_timer = 0.0
		_fila.pop_front()
		if _inventario:
			# Producao pronta cai no chao em frente ao Atelie: pegar
			# (auto-coleta/[E]/Guardiao) e que poe na mochila.
			var pos_atelie = Vector2.INF
			var main_oficina = get_parent()
			if main_oficina:
				for c in main_oficina.get_children():
					if c.get("building_id") in ["oficina", "atelie"] and not c.is_queued_for_deletion():
						pos_atelie = c.global_position + Vector2(randf_range(-40.0, 40.0), 64.0)
						break
			_inventario.dropar_recompensa(item_id, 1, "producao", pos_atelie)
		emit_signal("aviso_exibido", "Atelie entregou 1 " + _receitas()[item_id]["nome"] + "!")

## Avanca a producao (usado em teste pelo caminho real, sem esperar o relogio).
func avancar_producao(segundos: float) -> void:
	_process(segundos)

## Progresso do item na fila do Atelie, para a barrinha sobre ele.
func progresso_item() -> Dictionary:
	if _fila.is_empty():
		return {}
	var tempo = float(_receitas()[_fila[0]]["tempo"])
	return {"item": _fila[0], "fracao": clampf(_timer / maxf(tempo, 0.1), 0.0, 1.0)}

func montar_guardiao() -> Node2D:
	var main = get_parent()
	if not tem_oficina() or not IlhaSystemScript.tem_ponte(main):
		emit_signal("aviso_exibido", "Guardioes sao conquista de progressao: precisa do Atelie e da Ponte de Raizes!")
		return null
	var construcao = main.get_node_or_null("ConstrucaoSystem") if main else null
	if construcao and guardioes().size() >= construcao.limite_guardioes:
		emit_signal("aviso_exibido", "Limite de Guardioes atingido! Construa um Ninho dos Guardioes.")
		return null
	var custo = custo_guardiao()
	if not _tem(custo):
		emit_signal("aviso_exibido", "Faltam recursos para montar o Guardiao (o custo cresce a cada Guardiao)")
		return null
	_pagar(custo)
	var def = load("res://scripts/data/robo.tres")
	var guardiao = preload("res://scripts/core/worker.gd").new()
	guardiao.name = "Guardiao" + str(guardioes().size() + 1)
	guardiao.set("eh_robo", true)
	guardiao.set("worker_color", Color(0.55, 0.42, 0.28, 1.0))
	guardiao.set("speed", def.velocidade)
	guardiao.set("vida_maxima", def.vida_maxima)
	guardiao.set("vida", def.vida_maxima)
	var pos = Vector2(1980, 1980)
	for c in main.get_children():
		if (c.get("building_id") != null) and c.building_id == "oficina":
			pos = c.global_position + Vector2(80, 40)
			break
	guardiao.global_position = pos
	main.add_child(guardiao)
	if _inventario:
		_inventario.adicionar("robo_montado", 1)
	emit_signal("aviso_exibido", "Guardiao de Madeira montado! Ele bebe Essencia para trabalhar.")
	return guardiao

func montar_robo() -> Node2D:  # nome interno antigo
	return montar_guardiao()

func custo_lutador() -> Dictionary:
	var custo = custo_guardiao()
	custo["ferro"] = int(custo.get("ferro", 0)) + 2
	custo["essencia"] = int(custo.get("essencia", 0)) + 3
	return custo

func montar_lutador() -> Node2D:
	var main = get_parent()
	if not tem_oficina() or not IlhaSystemScript.tem_ponte(main):
		emit_signal("aviso_exibido", "Guardiao Lutador exige o Atelie e a Ponte de Raizes!")
		return null
	var construcao = main.get_node_or_null("ConstrucaoSystem") if main else null
	if construcao and guardioes().size() >= construcao.limite_guardioes:
		emit_signal("aviso_exibido", "Limite de Guardioes atingido! Construa um Ninho dos Guardioes.")
		return null
	var custo = custo_lutador()
	if not _tem(custo):
		emit_signal("aviso_exibido", "Faltam recursos para montar o Guardiao Lutador")
		return null
	_pagar(custo)
	var def = load("res://scripts/data/robo.tres")
	var lutador = preload("res://scripts/core/worker.gd").new()
	lutador.name = "Lutador" + str(guardioes().size() + 1)
	lutador.set("eh_robo", true)
	lutador.set("eh_lutador", true)
	lutador.set("worker_color", Color(0.5, 0.36, 0.22, 1.0))
	lutador.set("speed", def.velocidade)
	lutador.set("vida_maxima", def.vida_maxima + 40)
	lutador.set("vida", def.vida_maxima + 40)
	var pos = Vector2(1980, 1980)
	for c in main.get_children():
		if (c.get("building_id") != null) and c.building_id == "oficina":
			pos = c.global_position + Vector2(80, 40)
			break
	lutador.global_position = pos
	main.add_child(lutador)
	lutador.definir_ordem("lutar_proteger")
	if _inventario:
		_inventario.adicionar("robo_montado", 1)
	emit_signal("aviso_exibido", "Guardiao Lutador montado! Clique nele ou chegue perto e aperte E para trocar o modo.")
	return lutador

func transformar_lutador(guardiao) -> bool:
	if not is_instance_valid(guardiao) or guardiao.eh_lutador:
		return false
	var custo = {"ferro": 2, "essencia": 3}
	if not _tem(custo):
		emit_signal("aviso_exibido", "Faltam 2 Ferro e 3 Essencia para armar o Guardiao Lutador")
		return false
	_pagar(custo)
	guardiao.eh_lutador = true
	guardiao.vida_maxima += 40
	guardiao.vida += 40
	guardiao.definir_ordem("lutar_proteger")
	emit_signal("aviso_exibido", guardiao.name + " agora e Guardiao Lutador (Proteger a clareira)!")
	return true

func zerar() -> void:
	_fila.clear()
	_timer = 0.0

## Familia de Guardioes: montar ja com papel (custo extra por papel
## especializado; coletor e o basico). Progressao: lutadores e
## transportador pedem Ferro/Essencia, construtor/cuidador Tabua/Comida.
const CUSTO_EXTRA_PAPEL := {
	"coletor": {}, "carregador": {"fibra": 4},
	"transportador": {"ferro": 2, "essencia": 2},
	"cacador": {"ferro": 3, "essencia": 3},
	"defensor": {"ferro": 2, "tabua": 4},
	"construtor": {"tabua": 6, "ferro": 1},
	"cuidador": {"comida": 4, "fibra": 4},
}

func custo_papel(papel: String) -> Dictionary:
	var custo = custo_guardiao()
	for res_id in CUSTO_EXTRA_PAPEL.get(papel, {}).keys():
		custo[res_id] = int(custo.get(res_id, 0)) + int(CUSTO_EXTRA_PAPEL[papel][res_id])
	return custo

func montar_papel(papel: String) -> Node2D:
	# Pre-confere o custo TOTAL (basico+extra) antes de montar: sem
	# o extra, nao monta nada nem cobra o basico.
	if not _tem(custo_papel(papel)):
		emit_signal("aviso_exibido", "Faltam recursos para montar Guardiao com esse papel (custo total).")
		return null
	var guardiao = montar_guardiao()
	if not guardiao:
		return null
	var extra = CUSTO_EXTRA_PAPEL.get(papel, {})
	for res_id in extra.keys():
		_inventario.remover(res_id, int(extra[res_id]))
	guardiao.definir_papel(papel)
	emit_signal("aviso_exibido", "Guardiao " + guardiao.nome_papel() + " montado! " + str(guardiao.PAPEIS[papel]["descricao"]))
	return guardiao

func contagem_papeis() -> Dictionary:
	var contagem = {}
	for w in guardioes():
		var papel = str(w.get("papel"))
		contagem[papel] = int(contagem.get(papel, 0)) + 1
	return contagem
