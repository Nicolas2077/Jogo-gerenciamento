extends Node

## Desafios da Clareira: metas de producao, construcoes, ilhas,
## Guardioes, pesquisas, criaturas e sombras, com recompensa uma
## vez so. O pago mora no inventario (desafio_pago_<id>), entao o
## save guarda e reabrir nunca paga de novo.

signal aviso_exibido(mensagem: String)

const DESAFIOS := [
	{"id": "primeira_ponte", "nome": "Primeira Ponte", "meta": 1, "metrica": "pontes",
		"descricao": "Abra 1 bosque com uma ponte", "recompensa": {"essencia": 5}},
	{"id": "tres_bosques", "nome": "Explorador dos Bosques", "meta": 3, "metrica": "pontes",
		"descricao": "Abra 3 bosques", "recompensa": {"cristal": 3, "essencia": 8}},
	{"id": "cinco_bosques", "nome": "Coracao Aberto", "meta": 5, "metrica": "pontes",
		"descricao": "Abra os 5 bosques ate o Coracao", "recompensa": {"essencia_concentrada": 2}},
	{"id": "vila_pequena", "nome": "Vila Pequena", "meta": 5, "metrica": "construcoes",
		"descricao": "Tenha 5 construcoes na vila", "recompensa": {"wood": 10, "stone": 6}},
	{"id": "vila_grande", "nome": "Vila da Floresta", "meta": 15, "metrica": "construcoes",
		"descricao": "Tenha 15 construcoes na vila", "recompensa": {"tabua": 8, "essencia": 10}},
	{"id": "primeiro_guardiao", "nome": "Primeiro Guardiao", "meta": 1, "metrica": "guardioes",
		"descricao": "Monte 1 Guardiao de Madeira", "recompensa": {"essencia": 6}},
	{"id": "tres_guardioes", "nome": "Patrulha de Madeira", "meta": 3, "metrica": "guardioes",
		"descricao": "Tenha 3 Guardioes ativos", "recompensa": {"ferro": 6, "essencia": 8}},
	{"id": "saberes_3", "nome": "Saberes da Floresta", "meta": 3, "metrica": "pesquisas",
		"descricao": "Pesquise 3 saberes", "recompensa": {"essencia": 8}},
	{"id": "saberes_6", "nome": "Biblioteca Viva", "meta": 6, "metrica": "pesquisas",
		"descricao": "Pesquise 6 saberes", "recompensa": {"cristal": 4}},
	{"id": "queima_10", "nome": "Fogueira Acesa", "meta": 10, "metrica": "comida_convertida",
		"descricao": "Queime 10 Comida na Fogueira (manual, com E)", "recompensa": {"essencia": 10}},
	{"id": "colheita_20", "nome": "Colheita Farta", "meta": 20, "metrica": "comida_colhida",
		"descricao": "Colha 20 Comida das Hortas", "recompensa": {"semente": 5, "essencia": 5}},
	{"id": "sombras_10", "nome": "Chama Valente", "meta": 10, "metrica": "sombras_derrotadas",
		"descricao": "Derrote 10 sombras nas outras ilhas", "recompensa": {"ferro": 8, "essencia": 10}},
	{"id": "criaturas_5", "nome": "Amigo dos Bichinhos", "meta": 5, "metrica": "criaturas_alimentadas",
		"descricao": "Alimente criaturas 5 vezes no Comedouro", "recompensa": {"mel": 3, "essencia": 6}},
	{"id": "celeiro_50", "nome": "Celeiro Cheio", "meta": 50, "metrica": "celeiro_total",
		"descricao": "Guarde 50 itens no Tronco-Celeiro", "recompensa": {"tabua": 10}},
	{"id": "anel_completo", "nome": "Anel Completo", "meta": 6, "metrica": "pontes",
		"descricao": "Abra os 6 bosques em volta da Clareira", "recompensa": {"orvalho_dourado": 5, "essencia": 15}},
	{"id": "orvalho_20", "nome": "Colheita do Amanhecer", "meta": 20, "metrica": "orvalho_coletado",
		"descricao": "Colete 20 Orvalho Dourado", "recompensa": {"essencia_concentrada": 3}},
]

var _timer: float = 0.0
var _suspenso: bool = false

func _inventario():
	var main = get_parent()
	return main.get_node_or_null("InventarioSystem") if main else null

func definir_suspenso(valor: bool) -> void:
	_suspenso = valor

func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 1.0
		verificar()

func metrica_atual(metrica: String) -> int:
	var main = get_parent()
	var inventario = _inventario()
	if not main or not inventario:
		return 0
	match metrica:
		"pontes":
			var total = 0
			for c in main.get_children():
				if c.get("building_id") in ["ponte", "ponte2", "ponte3", "ponte4", "ponte5", "ponte6"] and not c.is_queued_for_deletion():
					total += 1
			return total
		"construcoes":
			var total_c = 0
			for c in main.get_children():
				if c.get("building_id") != null and not c.is_queued_for_deletion():
					total_c += 1
			return total_c
		"guardioes":
			return get_tree().get_nodes_in_group("workers").filter(
				func(w): return is_instance_valid(w) and not w.is_queued_for_deletion()).size()
		"pesquisas":
			var total_p = 0
			for chave in inventario._itens.keys():
				if str(chave).begins_with("tec_"):
					total_p += 1
			return total_p
		"celeiro_total":
			var total_s = 0
			for chave in inventario._celeiro.keys():
				total_s += int(inventario._celeiro[chave])
			return total_s
		_:
			return inventario.consultar(metrica)

func pago(desafio_id: String) -> bool:
	var inventario = _inventario()
	return inventario != null and inventario.consultar("desafio_pago_" + desafio_id) > 0

func verificar() -> int:
	if _suspenso:
		return 0
	var inventario = _inventario()
	if not inventario:
		return 0
	var pagos_agora = 0
	for desafio in DESAFIOS:
		if pago(str(desafio["id"])):
			continue
		if metrica_atual(str(desafio["metrica"])) >= int(desafio["meta"]):
			inventario.adicionar("desafio_pago_" + str(desafio["id"]), 1)
			for item_id in desafio["recompensa"].keys():
				inventario.dropar_recompensa(str(item_id), int(desafio["recompensa"][item_id]), "desafio")
			var xp_sys = get_parent().get_node_or_null("XpSystem")
			if xp_sys:
				xp_sys.ganhar(25, "desafio")
			emit_signal("aviso_exibido", "Desafio completo: " + str(desafio["nome"]) + "! Recompensa entregue.")
			pagos_agora += 1
	return pagos_agora

func proximo_texto() -> String:
	for desafio in DESAFIOS:
		if not pago(str(desafio["id"])):
			return "Desafio: " + str(desafio["nome"]) + " " + str(mini(metrica_atual(str(desafio["metrica"])), int(desafio["meta"]))) + "/" + str(desafio["meta"])
	return "Desafios: todos completos!"

func desafios_texto() -> String:
	var linhas: Array[String] = []
	for desafio in DESAFIOS:
		var atual = mini(metrica_atual(str(desafio["metrica"])), int(desafio["meta"]))
		var estado = "COMPLETO" if pago(str(desafio["id"])) else str(atual) + "/" + str(desafio["meta"])
		var recompensa: Array[String] = []
		for item_id in desafio["recompensa"].keys():
			recompensa.append(str(int(desafio["recompensa"][item_id])) + " " + str(item_id))
		linhas.append("%s [%s] - %s (recompensa: %s)" % [
			str(desafio["nome"]), estado, str(desafio["descricao"]), ", ".join(recompensa)])
	return "\n".join(linhas)
