extends Node

## Logistica da vila: fila de tarefas com prioridades.
## O Guardiao livre pega a tarefa de maior prioridade; nenhum alvo
## tem dois Guardioes; tarefa devolvida (travou, ordem mudou, caiu)
## perde prioridade e volta para a fila. Tarefas: colher Horta,
## abastecer receita/Fogueira/Comedouro/Tronco Flutuante a partir
## do Celeiro, depositar item do chao e coletar recurso.
## O Tronco Flutuante leva carga entre estacoes (outras ilhas).

signal aviso_exibido(mensagem: String)

const PRIORIDADES := {
	"colher_horta": 90,
	"abastecer_essencia": 80,
	"abastecer_comedouro": 70,
	"abastecer_receita": 65,
	"depositar": 60,
	"coletar": 50,
	"abastecer_transporte": 35,
}

var _tarefas: Array = []
var _proximo_id: int = 1
var _timer_scan: float = 0.0
var _timer_transporte: float = 0.0

func _main() -> Node:
	return get_parent()

func _inventario():
	var main = _main()
	return main.get_node_or_null("InventarioSystem") if main else null

func _process(delta: float) -> void:
	_timer_scan -= delta
	if _timer_scan <= 0.0:
		_timer_scan = 1.0
		atualizar_tarefas()
	_timer_transporte -= delta
	if _timer_transporte <= 0.0:
		_timer_transporte = 1.5
		_atualizar_transporte()

func _construcoes(id_procurado: String = "") -> Array:
	var resultado: Array = []
	var main = _main()
	if not main:
		return resultado
	for c in main.get_children():
		if c.get("building_id") != null and not c.is_queued_for_deletion():
			if id_procurado == "" or str(c.building_id) == id_procurado:
				resultado.append(c)
	return resultado

func _primeira_construcao(ids: Array):
	for id_procurado in ids:
		var achadas = _construcoes(str(id_procurado))
		if not achadas.is_empty():
			return achadas[0]
	return null

func _ja_existe(tipo: String, alvo) -> bool:
	for tarefa in _tarefas:
		if tarefa["tipo"] == tipo and tarefa["alvo"] == alvo:
			return true
	return false

func _nova_tarefa(tipo: String, alvo, origem, destino, item_id: String, qtd: int, descricao: String) -> Dictionary:
	var tarefa = {
		"id": _proximo_id, "tipo": tipo,
		"prioridade": int(PRIORIDADES.get(tipo, 10)),
		"alvo": alvo, "origem": origem, "destino": destino,
		"item": item_id, "qtd": qtd, "descricao": descricao,
		"atribuido_a": null, "devolucoes": 0,
	}
	_proximo_id += 1
	_tarefas.append(tarefa)
	return tarefa

func atualizar_tarefas() -> Array:
	var main = _main()
	var inventario = _inventario()
	if not main or not inventario:
		return _tarefas
	var vivas: Array = []
	for tarefa in _tarefas:
		var alvo = tarefa["alvo"]
		if alvo != null and not is_instance_valid(alvo):
			continue
		if tarefa["tipo"] == "colher_horta" and is_instance_valid(alvo) and not alvo.esta_pronta():
			continue
		if tarefa["tipo"] == "depositar" and is_instance_valid(alvo) and alvo.is_queued_for_deletion():
			continue
		vivas.append(tarefa)
	_tarefas = vivas

	var celeiro = _primeira_construcao(["deposito", "celeiro", "bau_grande"])
	for horta in _construcoes("fazenda"):
		if horta.has_method("esta_pronta") and horta.esta_pronta() and not _ja_existe("colher_horta", horta):
			_nova_tarefa("colher_horta", horta, horta, celeiro, "comida", 1, "Colher a Horta pronta")
	for fogueira in _construcoes("fogueira") + _construcoes("moinho"):
		var estoque = int(fogueira.get("estoque_comida")) if fogueira.get("estoque_comida") != null else 0
		if estoque < 2 and inventario.consultar("essencia") < 6 and inventario.consultar_celeiro("comida") > 0 and celeiro and not _ja_existe("abastecer_essencia", fogueira):
			_nova_tarefa("abastecer_essencia", fogueira, celeiro, fogueira, "comida",
				mini(3, inventario.consultar_celeiro("comida")), "Abastecer a Fogueira com Comida do Celeiro")
	for comedouro in _construcoes("comedouro"):
		var estoque_c = int(comedouro.get("estoque_comida")) if comedouro.get("estoque_comida") != null else 0
		if estoque_c < 2 and inventario.consultar_celeiro("comida") > 0 and celeiro and not _ja_existe("abastecer_comedouro", comedouro):
			_nova_tarefa("abastecer_comedouro", comedouro, celeiro, comedouro, "comida",
				mini(4, inventario.consultar_celeiro("comida")), "Abastecer o Comedouro das criaturas")
	var construcao_sys = main.get_node_or_null("ConstrucaoSystem")
	if construcao_sys and celeiro:
		for c in _construcoes():
			var def = construcao_sys.building_definitions.get(str(c.building_id))
			if not def or def.producao_id == "" or def.consome_id == "" or def.consome_qtd <= 0:
				continue
			var no_estoque = int(c.estoque.get(def.consome_id, 0)) if c.get("estoque") != null else 0
			if inventario.consultar(def.consome_id) + no_estoque < def.consome_qtd and inventario.consultar_celeiro(def.consome_id) > 0 and not _ja_existe("abastecer_receita", c):
				_nova_tarefa("abastecer_receita", c, celeiro, c, def.consome_id,
					mini(def.consome_qtd * 3, inventario.consultar_celeiro(def.consome_id)),
					"Abastecer " + def.nome + " com insumo do Celeiro")
	if celeiro:
		for item in get_tree().get_nodes_in_group("itens_chao"):
			# TODO drop vira tarefa de depositar (arvore, Luma, producao,
			# inimigo, recompensa...). Reservado ja tem dono coletando.
			# A atribuicao nao rouba drop pertinho do Espirito (jogador
			# indo pegar), salvo drop esquecido ha mais de 15s.
			if is_instance_valid(item) and not item.is_queued_for_deletion() and not item.reservado() and not _ja_existe("depositar", item):
				_nova_tarefa("depositar", item, item, celeiro, str(item.item_id), int(item.quantidade),
					"Depositar item do chao no Celeiro")
	var estacoes = _construcoes("tronco_flutuante")
	if estacoes.size() >= 2 and celeiro:
		for estacao in estacoes:
			var total_estoque = 0
			if estacao.get("estoque") != null:
				for item_id in estacao.estoque.keys():
					total_estoque += int(estacao.estoque[item_id])
			if total_estoque > 0 or _ja_existe("abastecer_transporte", estacao):
				continue
			for item_id in ["tabua", "ferro", "comida", "wood", "stone", "cristal"]:
				if inventario.consultar_celeiro(item_id) >= 3:
					_nova_tarefa("abastecer_transporte", estacao, celeiro, estacao, item_id, 5,
						"Carregar o Tronco Flutuante para a outra ilha")
					break
	return _tarefas

func tarefas() -> Array:
	return _tarefas.duplicate()

func tarefas_livres() -> Array:
	var livres: Array = []
	for tarefa in _tarefas:
		if tarefa["atribuido_a"] == null:
			livres.append(tarefa)
	livres.sort_custom(func(a, b): return int(a["prioridade"]) > int(b["prioridade"]))
	return livres

func atribuir(guardiao) -> Dictionary:
	atualizar_tarefas()
	var IlhaScript = preload("res://scripts/systems/ilha_sistema.gd")
	var player_log = _main().get_node_or_null("Player") if _main() else null
	for tarefa in tarefas_livres():
		var alvo = tarefa["alvo"]
		if tarefa["tipo"] == "depositar" and alvo != null and is_instance_valid(alvo) and player_log:
			if alvo.global_position.distance_to(player_log.global_position) < 240.0 and float(alvo.idade) < 15.0:
				continue  # jogador pertinho: drop e dele, nao rouba
		if alvo != null and is_instance_valid(alvo):
			if not IlhaScript.alcancavel(guardiao.global_position, alvo.global_position, _main()):
				continue
		tarefa["atribuido_a"] = guardiao
		return tarefa
	var main = _main()
	if main:
		var ocupados: Array = []
		for tarefa in _tarefas:
			if tarefa["atribuido_a"] != null and tarefa["alvo"] != null:
				ocupados.append(tarefa["alvo"])
		var melhor = null
		var menor = INF
		for c in main.get_children():
			if c.get("resource_id") != null and is_instance_valid(c) and c.quantidade_restante > 0 and c not in ocupados:
				if not IlhaScript.alcancavel(guardiao.global_position, c.global_position, main):
					continue
				var d = guardiao.global_position.distance_to(c.global_position)
				if d < menor:
					menor = d
					melhor = c
		if melhor:
			var tarefa_coleta = _nova_tarefa("coletar", melhor, melhor,
				_primeira_construcao(["deposito", "casa", "fogueira"]),
				str(melhor.resource_id), 1, "Coletar recurso e entregar")
			tarefa_coleta["atribuido_a"] = guardiao
			return tarefa_coleta
	return {}

func concluir(tarefa: Dictionary) -> void:
	_tarefas.erase(tarefa)

func devolver(tarefa: Dictionary, _motivo: String = "") -> void:
	if tarefa.is_empty() or tarefa not in _tarefas:
		return
	tarefa["atribuido_a"] = null
	tarefa["devolucoes"] = int(tarefa["devolucoes"]) + 1
	tarefa["prioridade"] = maxi(5, int(tarefa["prioridade"]) - 15)

func devolver_do_guardiao(guardiao) -> void:
	for tarefa in _tarefas:
		if tarefa["atribuido_a"] == guardiao:
			devolver(tarefa, "guardiao liberado")

func tarefas_texto() -> String:
	atualizar_tarefas()
	if _tarefas.is_empty():
		return "Nenhuma tarefa agora. A vila esta em ordem: construa, plante ou abra uma ponte e a logistica cria trabalho."
	var ordenadas = _tarefas.duplicate()
	ordenadas.sort_custom(func(a, b): return int(a["prioridade"]) > int(b["prioridade"]))
	var linhas: Array[String] = []
	for tarefa in ordenadas:
		var quem = "livre"
		if tarefa["atribuido_a"] != null and is_instance_valid(tarefa["atribuido_a"]):
			quem = str(tarefa["atribuido_a"].name)
		var devolvida = ""
		if int(tarefa["devolucoes"]) > 0:
			devolvida = " (devolvida " + str(tarefa["devolucoes"]) + "x, prioridade caiu)"
		linhas.append("[P%d] %s - %s%s" % [int(tarefa["prioridade"]), str(tarefa["descricao"]), quem, devolvida])
	var transporte = transporte_texto()
	if transporte != "":
		linhas.append(transporte)
	return "\n".join(linhas)

func transporte_texto() -> String:
	for no in get_tree().get_nodes_in_group("transporte"):
		if is_instance_valid(no):
			return "Tronco Flutuante a caminho com " + str(no.carga_total()) + " itens (" + no.estado_atual() + ")."
	var estacoes = _construcoes("tronco_flutuante")
	if estacoes.size() == 1:
		return "Uma Estacao do Tronco Flutuante pronta: construa outra em outra ilha/Celeiro para o tronco viajar."
	if estacoes.size() >= 2:
		return "Estacoes do Tronco Flutuante ligadas: carregue uma estacao (E perto dela) e o tronco leva a carga."
	return ""

func _atualizar_transporte() -> void:
	if not get_tree().get_nodes_in_group("transporte").is_empty():
		return
	var estacoes = _construcoes("tronco_flutuante")
	if estacoes.size() < 2:
		return
	for estacao in estacoes:
		if estacao.get("estoque") == null:
			continue
		var carga: Dictionary = {}
		var total = 0
		for item_id in estacao.estoque.keys():
			var qtd = int(estacao.estoque[item_id])
			if qtd > 0 and total < 10:
				var leva = mini(qtd, 10 - total)
				carga[item_id] = leva
				total += leva
		if total <= 0:
			continue
		for item_id in carga.keys():
			estacao.estoque[item_id] = int(estacao.estoque[item_id]) - int(carga[item_id])
			if int(estacao.estoque[item_id]) <= 0:
				estacao.estoque.erase(item_id)
		var destino = estacoes[0] if estacoes[1] == estacao else estacoes[1]
		var maior = -1.0
		for outra in estacoes:
			if outra != estacao and estacao.global_position.distance_to(outra.global_position) > maior:
				maior = estacao.global_position.distance_to(outra.global_position)
				destino = outra
		var tronco = preload("res://scripts/core/transporte.gd").new()
		tronco.name = "TroncoFlutuante"
		tronco.add_to_group("transporte")
		var tec = _main().get_node_or_null("TecnologiaSystem")
		if tec and tec.pesquisada("logistica_viva"):
			tronco.velocidade = 260.0
		_main().add_child(tronco)
		tronco.iniciar(estacao, destino, carga)
		emit_signal("aviso_exibido", "Tronco Flutuante partiu com " + str(total) + " itens para a outra estacao!")
		return

func salvar_estado() -> Array:
	var linhas: Array = []
	for no in get_tree().get_nodes_in_group("transporte"):
		if is_instance_valid(no):
			var carga_txt: Array[String] = []
			for item_id in no.carga.keys():
				carga_txt.append(str(item_id) + ":" + str(int(no.carga[item_id])))
			linhas.append("transporte=" + str(no.global_position.x) + "," + str(no.global_position.y) + "," + ";".join(carga_txt))
	return linhas

func zerar() -> void:
	_tarefas.clear()
	for no in get_tree().get_nodes_in_group("transporte"):
		no.queue_free()
