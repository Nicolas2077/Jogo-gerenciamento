extends Node

const SAVE_PATH := "user://save.txt"
const IlhaScript = preload("res://scripts/systems/ilha_sistema.gd")
const SAVE_VERSION := 1
const AUTO_SAVE_INTERVAL := 30.0
const LIMITE_BASE := 2

var _auto_save_timer: float = 0.0

var _inventario
var _construcao
var _objetivo_sys = null
var _player: Node2D
var _main: Node

func _ready() -> void:
	_main = get_tree().get_root().find_child("Main", true, false)
	if _main:
		_inventario = _main.get_node_or_null("InventarioSystem")
		_construcao = _main.get_node_or_null("ConstrucaoSystem")
		_objetivo_sys = _main.get_node_or_null("ObjetivoSystem")
		_player = _main.get_node_or_null("Player")
	# Ao abrir o jogo de verdade (Main é a cena atual), carrega o save.
	# Nos testes a cena é instanciada à mão, então não carrega e a suíte
	# continua determinística mesmo havendo um save do jogador.
	if _main and get_tree().current_scene == _main:
		call_deferred("_carregar_ao_abrir")

func _carregar_ao_abrir() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		carregar()

func _process(delta: float) -> void:
	_auto_save_timer += delta
	if _auto_save_timer >= AUTO_SAVE_INTERVAL:
		_auto_save_timer = 0.0
		salvar()

func _notification(what: int) -> void:
	if what == Node.NOTIFICATION_WM_CLOSE_REQUEST:
		salvar()

func salvar() -> void:
	var linhas = []
	linhas.append("version=" + str(SAVE_VERSION))

	if _inventario:
		var itens = _inventario._itens
		for chave in itens.keys():
			linhas.append("inv:" + chave + "=" + str(itens[chave]))
		for chave in _inventario._celeiro.keys():
			linhas.append("celeiro:" + chave + "=" + str(_inventario._celeiro[chave]))
		# Ordem dos slots (arrastar-e-soltar): mochila e Celeiro
		linhas.append("ordem_mochila=" + ",".join(_inventario.tipos_na_mochila()))
		linhas.append("ordem_celeiro=" + ",".join(_inventario.tipos_no_celeiro()))

	if _main:
		for c in _main.get_children():
			if (c.get("building_id") != null) and is_instance_valid(c) and not c.is_queued_for_deletion():
				var linha = "build:" + c.building_id + "=" + str(c.global_position.x) + "," + str(c.global_position.y)
				# Fazenda também salva o estágio de crescimento
				if (c.get("building_id") != null) and c.building_id == "fazenda" and c.has_method("esta_pronta"):
					linha += "," + str(c._estagio)
				var estoque_txt: Array[String] = []
				if c.get("estoque") != null:
					for item_id in c.estoque.keys():
						if int(c.estoque[item_id]) > 0:
							estoque_txt.append(str(item_id) + ":" + str(int(c.estoque[item_id])))
				linha += ";" + str(int(c.estoque_comida)) + ";" + ",".join(estoque_txt)
				linhas.append(linha)

	for w in get_tree().get_nodes_in_group("workers"):
		if is_instance_valid(w) and not w.is_queued_for_deletion():
			var exp_txt = ""
			for ordem_exp in ["coletar", "transportar", "guardar", "defender",
					"lutar_seguir", "lutar_proteger", "lutar_cacar"]:
				exp_txt += str(int(w.experiencia.get(ordem_exp, 0))) + ";"
			var tipo_worker = "lutador" if w.get("eh_lutador") == true else "robo"
			linhas.append("worker=" + str(w.global_position.x) + "," + str(w.global_position.y) + "," + tipo_worker + "," + w.ordem + "," + exp_txt + "," + str(w.vida) + "," + str(w.vida_maxima) + "," + str(w.get("papel")))

	if _player and is_instance_valid(_player):
		linhas.append("player=" + str(_player.global_position.x) + "," + str(_player.global_position.y))

	# Luma, a fadinha: coletas, falas ja vistas e posicao
	var fada = _main.get_node_or_null("Fada") if _main else null
	if fada and fada.has_method("salvar_estado"):
		var estado_fada = fada.salvar_estado()
		linhas.append("fada=" + str(estado_fada["coletas"]) + "," + str(estado_fada["x"]) + "," + str(estado_fada["y"]) + "," + ";".join(estado_fada["falas"]))

	for criatura in get_tree().get_nodes_in_group("criaturas"):
		if is_instance_valid(criatura) and not criatura.is_queued_for_deletion():
			var estado_criatura = criatura.salvar_estado()
			linhas.append("criatura=" + str(estado_criatura["especie"]) + "," + str(estado_criatura["nome"]) + "," + str(estado_criatura["x"]) + "," + str(estado_criatura["y"]) + "," + str(estado_criatura["fome"]) + "," + str(estado_criatura["vida"]))

	var logistica_salvar = _main.get_node_or_null("LogisticaSystem") if _main else null
	if logistica_salvar:
		for linha_transporte in logistica_salvar.salvar_estado():
			linhas.append(linha_transporte)

	# Itens dropados no chao: persistem, sem duplicar no load
	for item in get_tree().get_nodes_in_group("itens_chao"):
		if is_instance_valid(item) and not item.is_queued_for_deletion():
			linhas.append("chao:" + str(item.item_id) + "=" + str(item.quantidade) + "," + str(item.global_position.x) + "," + str(item.global_position.y))

	# Quantidade restante de cada recurso (0 = esgotado, renasce depois)
	for r in get_tree().get_nodes_in_group("recursos"):
		if (r.get("resource_id") != null) and is_instance_valid(r):
			linhas.append("res:" + str(r.global_position.x) + "," + str(r.global_position.y) + "=" + str(r.quantidade_restante))

	# Estado dos objetivos
	if _objetivo_sys:
		var estado = _objetivo_sys.salvar_estado()
		linhas.append("obj:index=" + str(estado["indice_atual"]))
		linhas.append("obj:progresso=" + str(estado["progresso"]))
		for pago in estado["recompensas_pagas"]:
			linhas.append("obj:pago=" + str(pago))

	var xp_sys = _main.get_node_or_null("XpSystem") if _main else null
	if xp_sys and xp_sys.has_method("salvar_estado"):
		var estado_xp = xp_sys.salvar_estado()
		linhas.append("xp:nivel=" + str(estado_xp["nivel"]))
		linhas.append("xp:xp=" + str(estado_xp["xp"]))
		linhas.append("xp:pontos=" + str(estado_xp["pontos"]))

	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(linhas))
		file.close()

func _coords(texto: String) -> Vector2:
	var partes = texto.split(",")
	if partes.size() < 2:
		return Vector2.ZERO
	# Save do mapa antigo em faixa cai na ilha certa do anel.
	return IlhaScript.converter_posicao_antiga(Vector2(partes[0].to_float(), partes[1].to_float()))

func carregar() -> bool:
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_warning("Save não encontrado: " + SAVE_PATH)
		return false
	var texto = file.get_as_text()
	file.close()

	var linhas = texto.split("\n")
	var versao_valida = false
	for linha in linhas:
		if linha.begins_with("version="):
			if linha.substr(8) == str(SAVE_VERSION):
				versao_valida = true
			else:
				push_warning("Versão do save inválida")
				return false
	if not versao_valida:
		push_warning("Save sem versão válida")
		return false

	# XP primeiro e suspenso: carregar inventario/construcoes nao da XP.
	var xp_load = _main.get_node_or_null("XpSystem") if _main else null
	if xp_load:
		xp_load.definir_suspenso(true)
		var dados_xp = {"nivel": 1, "xp": 0, "pontos": 0}
		for linha in linhas:
			if linha.begins_with("xp:nivel="):
				dados_xp["nivel"] = linha.substr(9).to_int()
			elif linha.begins_with("xp:xp="):
				dados_xp["xp"] = linha.substr(6).to_int()
			elif linha.begins_with("xp:pontos="):
				dados_xp["pontos"] = linha.substr(10).to_int()
		xp_load.carregar_estado(dados_xp)

	# Objetivos PRIMEIRO: se o inventário/construções carregarem antes,
	# os sinais deles disparam com o objetivo ainda no estado inicial
	# (índice 0, nenhuma recompensa paga) e a recompensa paga de novo
	# a cada abertura. Restaurando o estado antes, nada repaga.
	if _objetivo_sys:
		var indice = -1
		var progresso = 0
		var pagos: Array[String] = []
		for linha in linhas:
			if linha.begins_with("obj:index="):
				indice = linha.substr(10).to_int()
			elif linha.begins_with("obj:progresso="):
				progresso = linha.substr(14).to_int()
			elif linha.begins_with("obj:pago="):
				pagos.append(linha.substr(9))
		if indice >= 0:
			var estado = {
				"indice_atual": indice,
				"progresso": progresso,
				"recompensas_pagas": pagos,
			}
			_objetivo_sys.carregar_estado(estado)

	# Inventário
	if _inventario:
		_inventario.limpar()
		for linha in linhas:
			if linha.begins_with("inv:"):
				var resto = linha.substr(4)
				var eq = resto.find("=")
				if eq > 0:
					var qtd = resto.substr(eq + 1).to_int()
					if qtd > 0:
						_inventario.adicionar(resto.substr(0, eq), qtd)

	# Conteudo do Celeiro (slots por tipo), sem duplicar
	if _inventario:
		_inventario._celeiro.clear()
		for linha in linhas:
			if linha.begins_with("celeiro:"):
				var resto_c = linha.substr(8)
				var eq_c = resto_c.find("=")
				if eq_c > 0 and resto_c.substr(eq_c + 1).to_int() > 0:
					_inventario._celeiro[resto_c.substr(0, eq_c)] = resto_c.substr(eq_c + 1).to_int()

	if _inventario:
		for linha in linhas:
			if linha.begins_with("ordem_mochila="):
				_inventario.definir_ordem_mochila(linha.substr(14).split(",", false))
			elif linha.begins_with("ordem_celeiro="):
				_inventario.definir_ordem_celeiro(linha.substr(14).split(",", false))

	# Itens no chao do save (remove os atuais p/ nao duplicar)
	if _main and _inventario:
		for item in get_tree().get_nodes_in_group("itens_chao"):
			if is_instance_valid(item):
				item.queue_free()
		for linha in linhas:
			if linha.begins_with("chao:"):
				var resto_ch = linha.substr(5)
				var eq_ch = resto_ch.find("=")
				if eq_ch > 0:
					var partes_ch = resto_ch.substr(eq_ch + 1).split(",")
					if partes_ch.size() >= 3:
						_inventario.dropar_no_chao(resto_ch.substr(0, eq_ch), partes_ch[0].to_int(), Vector2(partes_ch[1].to_float(), partes_ch[2].to_float()))

	# Construcoes: remove as atuais e recria as do save. O limite de
	# Guardioes volta a base e cada Ninho/Estabulo recriado soma o
	# bonus dos dados pelo sinal construcao_criada (sem somar de novo
	# aqui, senao conta em dobro).
	if _main and _construcao:
		for c in _main.get_children():
			if (c.get("building_id") != null):
				c.queue_free()
		_construcao.limite_guardioes = LIMITE_BASE
		for linha in linhas:
			if not linha.begins_with("build:"):
				continue
			var resto = linha.substr(6)
			var eq = resto.find("=")
			if eq < 0:
				continue
			var building_id = resto.substr(0, eq)
			if not _construcao.building_definitions.has(building_id):
				continue
			var def = _construcao.building_definitions[building_id]
			var eh_fazenda = (building_id == "fazenda")
			var resto_pos = resto.substr(eq + 1)
			var partes_estoque = resto_pos.split(";")
			var partes_pos = partes_estoque[0].split(",")
			var pos_salva = _coords(partes_pos[0] + "," + partes_pos[1])
			var nodo = _construcao.criar_no_construcao(def, pos_salva)
			_main.add_child(nodo)

			if partes_estoque.size() >= 2:
				nodo.estoque_comida = partes_estoque[1].to_int()
			if partes_estoque.size() >= 3 and partes_estoque[2] != "":
				for par_estoque in partes_estoque[2].split(","):
					var kv = par_estoque.split(":")
					if kv.size() == 2 and kv[1].to_int() > 0:
						nodo.estoque[kv[0]] = kv[1].to_int()

			# Restaura o estágio de crescimento da fazenda
			if eh_fazenda and partes_pos.size() >= 3:
				var estagio = partes_pos[2].to_int()
				var fazenda = nodo
				fazenda._estagio = estagio
				fazenda._timer_crescimento = 0.0
				fazenda._atualizar_visual()

			_construcao.emit_signal("construcao_criada", building_id, nodo.global_position)

	# Guardioes: reposiciona os que existem, cria os que faltam
	# (com visual/colisao) e remove os que sobram. Saves antigos com
	# outro tipo de worker carregam como Guardioes, sem duplicar.
	# Save sem nenhum Guardiao tambem limpa os atuais (comeco sozinho).
	var posicoes_salvas: Array[Vector2] = []
	var dados_salvos: Array = []
	for linha in linhas:
		if linha.begins_with("worker="):
			var partes = linha.substr(7).split(",")
			posicoes_salvas.append(_coords(partes[0] + "," + partes[1]))
			dados_salvos.append(partes)
	_ajustar_guardioes(posicoes_salvas, dados_salvos)

	var criaturas_sys = _main.get_node_or_null("CriaturasSystem") if _main else null
	if criaturas_sys:
		var dados_criaturas: Array = []
		for linha in linhas:
			if linha.begins_with("criatura="):
				var partes_cr = linha.substr(9).split(",")
				if partes_cr.size() >= 6:
					dados_criaturas.append({"especie": partes_cr[0], "nome": partes_cr[1],
						"x": partes_cr[2].to_float(), "y": partes_cr[3].to_float(),
						"fome": partes_cr[4].to_float(), "vida": partes_cr[5].to_int()})
		criaturas_sys.restaurar(dados_criaturas)

	for linha in linhas:
		if linha.begins_with("transporte="):
			var partes_tr = linha.substr(11).split(",")
			if partes_tr.size() >= 3 and partes_tr[2] != "":
				var pos_tr = Vector2(partes_tr[0].to_float(), partes_tr[1].to_float())
				var estacao_perto = null
				var menor_tr = INF
				for c in _main.get_children():
					if c.get("building_id") == "tronco_flutuante":
						var d_tr = pos_tr.distance_to(c.global_position)
						if d_tr < menor_tr:
							menor_tr = d_tr
							estacao_perto = c
				if estacao_perto:
					for par_carga in partes_tr[2].split(";"):
						var kv_carga = par_carga.split(":")
						if kv_carga.size() == 2 and kv_carga[1].to_int() > 0:
							estacao_perto.estoque[kv_carga[0]] = int(estacao_perto.estoque.get(kv_carga[0], 0)) + kv_carga[1].to_int()

	# Player
	if _player and is_instance_valid(_player):
		for linha in linhas:
			if linha.begins_with("player="):
				_player.global_position = _coords(linha.substr(7))
				break

	# Luma: restaura coletas/falas/posicao (save antigo sem fada: ela
	# simplesmente comeca do zero ao lado do Espirito).
	var fada_load = _main.get_node_or_null("Fada") if _main else null
	if fada_load and fada_load.has_method("carregar_estado"):
		for linha in linhas:
			if linha.begins_with("fada="):
				var partes_fada = linha.substr(5).split(",")
				if partes_fada.size() >= 3:
					fada_load.carregar_estado({
						"coletas": partes_fada[0].to_int(),
						"x": partes_fada[1].to_float(),
						"y": partes_fada[2].to_float(),
						"falas": partes_fada[3].split(";") if partes_fada.size() > 3 and partes_fada[3] != "" else [],
					})
				break

	# Recursos: quantidade restante por posição (formato novo "res:")
	# e compatibilidade com o formato antigo "depleted=".
	for linha in linhas:
		if linha.begins_with("res:"):
			var resto = linha.substr(4)
			var eq = resto.find("=")
			if eq < 0:
				continue
			var pos = _coords(resto.substr(0, eq))
			var qtd = resto.substr(eq + 1).to_int()
			for r in get_tree().get_nodes_in_group("recursos"):
				if (r.get("resource_id") != null) and r.global_position.distance_to(pos) < 16.0:
					r.definir_quantidade(qtd)
					break
		elif linha.begins_with("depleted="):
			var pos = _coords(linha.substr(9))
			for r in get_tree().get_nodes_in_group("recursos"):
				if (r.get("resource_id") != null) and r.global_position.distance_to(pos) < 16.0:
					r.definir_quantidade(0)
					break

	if xp_load:
		xp_load.definir_suspenso(false)
	return true

func _ajustar_guardioes(posicoes: Array[Vector2], dados: Array = []) -> void:
	var atuais = get_tree().get_nodes_in_group("workers").filter(
		func(w): return not w.is_queued_for_deletion())
	var worker_script = preload("res://scripts/core/worker.gd")
	var def_guardiao = load("res://scripts/data/robo.tres")
	for i in posicoes.size():
		var partes = dados[i] if i < dados.size() else []
		var guardiao
		if i < atuais.size():
			guardiao = atuais[i]
		else:
			guardiao = worker_script.new()
			_main.add_child(guardiao)
		# Todo worker do save vira Guardiao de Madeira (tipo unico).
		guardiao.name = "Guardiao" + str(i + 1)
		var eh_lutador_salvo = partes.size() > 2 and str(partes[2]) == "lutador"
		guardiao.set("eh_robo", true)
		guardiao.set("eh_lutador", eh_lutador_salvo)
		guardiao.set("worker_color", Color(0.5, 0.36, 0.22, 1.0) if eh_lutador_salvo else Color(0.55, 0.42, 0.28, 1.0))
		guardiao.set("speed", def_guardiao.velocidade)
		var vida_max_salva = def_guardiao.vida_maxima + (40 if eh_lutador_salvo else 0)
		if partes.size() > 6 and partes[6].to_int() > 0:
			vida_max_salva = partes[6].to_int()
		guardiao.set("vida_maxima", vida_max_salva)
		guardiao.set("vida", clampi(partes[5].to_int(), 1, vida_max_salva) if partes.size() > 5 and partes[5].to_int() > 0 else vida_max_salva)
		guardiao.set("desligado", false)
		guardiao.global_position = posicoes[i]
		if partes.size() > 3 and str(partes[3]) in ["coletar", "transportar", "guardar", "defender",
				"lutar_seguir", "lutar_proteger", "lutar_cacar"]:
			guardiao.set("ordem", partes[3])
			if str(partes[3]).begins_with("lutar_"):
				guardiao.set("eh_lutador", true)
		if partes.size() > 7 and str(partes[7]) != "":
			var vida_salva = guardiao.vida
			guardiao.definir_papel(str(partes[7]))
			# Papel nao apaga Lutador antigo (ordem lutar_*) nem cura no load.
			if eh_lutador_salvo or (partes.size() > 3 and str(partes[3]).begins_with("lutar_")):
				guardiao.set("eh_lutador", true)
			guardiao.set("vida_maxima", maxi(guardiao.vida_maxima, vida_max_salva))
			guardiao.set("vida", clampi(vida_salva, 1, guardiao.vida_maxima))
			if partes.size() > 3:
				guardiao.set("ordem", partes[3])
		if partes.size() > 4:
			var exps = partes[4].split(";")
			var ordens = ["coletar", "transportar", "guardar", "defender",
				"lutar_seguir", "lutar_proteger", "lutar_cacar"]
			for j in mini(exps.size(), ordens.size()):
				guardiao.experiencia[ordens[j]] = exps[j].to_int()
	for i in range(posicoes.size(), atuais.size()):
		atuais[i].queue_free()

func novo_jogo() -> void:
	# Apaga o save: sem isto o próximo carregamento traria o jogo antigo.
	var dir = DirAccess.open("user://")
	if dir and dir.file_exists("save.txt"):
		dir.remove("save.txt")
	if _inventario:
		_inventario.limpar()
	if _main:
		for c in _main.get_children():
			if (c.get("building_id") != null):
				c.queue_free()
	if _construcao:
		_construcao.limite_guardioes = LIMITE_BASE
	# Recomeca so com o Espirito: nenhum Guardiao, nenhuma construcao.
	var posicoes: Array[Vector2] = []
	_ajustar_guardioes(posicoes)
	for r in get_tree().get_nodes_in_group("recursos"):
		if (r.get("resource_id") != null) and r.definition:
			r.definir_quantidade(r.definition.quantidade_maxima)
	if _player and is_instance_valid(_player):
		_player.global_position = Vector2(1920, 1920)
		_player.vida_maxima = 100
		_player.vida = 100
		_player.folego = 100.0
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		inimigo.queue_free()
	var oficina = _main.get_node_or_null("OficinaSystem") if _main else null
	if oficina:
		oficina.zerar()
	var eventos = _main.get_node_or_null("EventosSystem") if _main else null
	if eventos:
		eventos.zerar()
	_auto_save_timer = 0.0
	var fada_novo = _main.get_node_or_null("Fada") if _main else null
	if fada_novo and fada_novo.has_method("zerar"):
		fada_novo.zerar()
	if _objetivo_sys:
		_objetivo_sys.zerar()
	var xp_novo = _main.get_node_or_null("XpSystem") if _main else null
	if xp_novo and xp_novo.has_method("zerar"):
		xp_novo.zerar()
	var logistica_novo = _main.get_node_or_null("LogisticaSystem") if _main else null
	if logistica_novo:
		logistica_novo.zerar()
	var criaturas_novo = _main.get_node_or_null("CriaturasSystem") if _main else null
	if criaturas_novo:
		criaturas_novo.zerar()
