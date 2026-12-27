extends Node
class_name DialogoSystem

## Conversa com NPCs: caixa de dialogo com nome e falas dos dados
## (.tres). Avanca com clique/tecla/botao A, fecha com B/ESC.
## Missao e aceita e entregue pela conversa: a acao acontece ao
## terminar o dialogo. Falas mudam antes/durante/depois.

signal dialogo_mudou(nome_npc: String, texto: String, indice: int, total: int)
signal dialogo_fechado()
signal aviso_exibido(mensagem: String)

const IDS := ["arvore_ancia", "mercador_errante", "ferreiro_casca", "pescadora_lago", "curandeira_flores"]

var definicoes: Dictionary = {}
var _inventario
var _npc_id: String = ""
var _falas: Array[String] = []
var _indice: int = 0
var _acao_final: String = ""  # aceitar, entregar, trocar, ""

func _init() -> void:
	for id_npc in IDS:
		var def = load("res://scripts/data/npc_" + id_npc + ".tres")
		if def:
			definicoes[id_npc] = def

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")

func aberto() -> bool:
	return _npc_id != ""

func npc_atual() -> String:
	return _npc_id

func estado_npc(id_npc: String) -> int:
	# 0 antes, 1 durante (missao aceita), 2 depois (entregue)
	return _inventario.consultar("npc_" + id_npc + "_estado") if _inventario else 0

func _definir_estado(id_npc: String, estado: int) -> void:
	if not _inventario:
		return
	var chave = "npc_" + id_npc + "_estado"
	_inventario.remover(chave, _inventario.consultar(chave))
	if estado > 0:
		_inventario.adicionar(chave, estado)

func iniciar(id_npc: String) -> bool:
	if not definicoes.has(id_npc) or aberto():
		return false
	var def = definicoes[id_npc]
	_npc_id = id_npc
	_indice = 0
	_acao_final = ""
	_falas = []
	if id_npc == "arvore_ancia":
		if _inventario and _inventario.consultar("falou_ancia") <= 0:
			_inventario.adicionar("falou_ancia", 1)
		_montar_falas_ancia(def)
	elif id_npc == "mercador_errante":
		var trocas = _inventario.consultar("npc_mercador_trocas") if _inventario else 0
		_falas.assign(def.falas_depois if trocas > 0 else def.falas_antes)
		if _inventario and _inventario.consultar("comida") >= def.entrega_qtd:
			_falas.append("Você tem Comida de sobra! Fechamos a troca agora?")
			_acao_final = "trocar"
		else:
			_falas.append("Sem 5 de Comida, sem troca. A Horta e a pesca enchem sua mochila!")
	else:
		var estado = estado_npc(id_npc)
		if estado == 0:
			_falas.assign(def.falas_antes)
			_acao_final = "aceitar"
		elif estado == 1:
			_falas.assign(def.falas_durante)
			if _inventario and _inventario.consultar(def.entrega_id) >= def.entrega_qtd:
				_falas.append("Você trouxe! Entrega feita, pequena chama. Aqui está sua recompensa.")
				_acao_final = "entregar"
		else:
			_falas.assign(def.falas_depois)
	if _falas.is_empty():
		_falas.append("...")
	_emitir()
	return true

func _montar_falas_ancia(def) -> void:
	var missoes = get_node_or_null("/root/Main/MissoesSystem")
	var missao = missoes.missao_atual() if missoes else null
	if not missao:
		_falas.assign(def.falas_depois)
		return
	if not missoes.ativa():
		_falas.assign(def.falas_antes)
		_falas.append("Pedido: " + missao.descricao + ". Recompensa da floresta ao entregar.")
		_acao_final = "aceitar_missao"
	elif _inventario and _inventario.consultar(missao.entrega_id) >= missao.entrega_qtd:
		_falas.assign(def.falas_durante)
		_falas.append("Você trouxe o que pedi: " + missao.titulo + ". A floresta agradece!")
		_acao_final = "entregar_missao"
	else:
		_falas.assign(def.falas_durante)
		_falas.append("Ainda falta: " + missao.descricao + " (" + str(_inventario.consultar(missao.entrega_id)) + "/" + str(missao.entrega_qtd) + ").")

func _emitir() -> void:
	var def = definicoes.get(_npc_id)
	emit_signal("dialogo_mudou", def.nome if def else _npc_id, _falas[_indice], _indice, _falas.size())

func texto_atual() -> String:
	return _falas[_indice] if aberto() and _indice < _falas.size() else ""

## Avanca uma fala; na ultima, executa a acao e fecha. True se fechou.
func avancar() -> bool:
	if not aberto():
		return false
	_indice += 1
	if _indice < _falas.size():
		_emitir()
		return false
	_executar_acao_final()
	fechar()
	return true

func fechar() -> void:
	if not aberto():
		return
	_npc_id = ""
	_falas = []
	_indice = 0
	_acao_final = ""
	emit_signal("dialogo_fechado")

func _executar_acao_final() -> void:
	var def = definicoes.get(_npc_id)
	if not def or _acao_final == "":
		return
	match _acao_final:
		"aceitar":
			_definir_estado(_npc_id, 1)
			emit_signal("aviso_exibido", "Missao aceita: " + def.missao_titulo + " - " + def.nome)
		"entregar":
			if _inventario.consultar(def.entrega_id) >= def.entrega_qtd:
				_inventario.remover(def.entrega_id, def.entrega_qtd)
				for res_id in def.recompensa.keys():
					_inventario.dropar_recompensa(res_id, int(def.recompensa[res_id]), "npc")
				_definir_estado(_npc_id, 2)
				emit_signal("aviso_exibido", "Missao entregue: " + def.missao_titulo + "! Recompensa recebida.")
		"trocar":
			if _inventario.consultar("comida") >= def.entrega_qtd:
				_inventario.remover("comida", def.entrega_qtd)
				for res_id in def.recompensa.keys():
					_inventario.dropar_recompensa(res_id, int(def.recompensa[res_id]), "npc")
				_inventario.adicionar("npc_mercador_trocas", 1)
				emit_signal("aviso_exibido", "Troca com o Mercador Errante: +2 Cristal!")
		"aceitar_missao", "entregar_missao":
			var missoes = get_node_or_null("/root/Main/MissoesSystem")
			if missoes:
				missoes.interagir()
