#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _main
var _arvores: Array = []
var _pedras: Array = []
var _alvo = null
var _pos_original: Vector2 = Vector2.ZERO
var _tempo_acumulado: float = 0.0
var _test_stage: int = 0
var _aguardando_frame: bool = false # recursos sao gerados com call_deferred

func _initialize():
	print("=== Testes de Recursos Espalhados e Renascimento ===")


	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena")
		quit(1)

	var main = scene.instantiate()
	get_root().add_child(main)
	_main = main

	# Os recursos gerados pelo GeracaoRecursos sao adicionados com call_deferred,
	# so estando disponiveis apos um frame.
	_aguardando_frame = true

func _process(delta: float) -> bool:
	_tempo_acumulado += delta

	if _aguardando_frame:
		_aguardando_frame = false
		_test_stage = 1
		return false

	if _test_stage == 1:
		for child in _main.get_children():
			if (child.get("resource_id") != null):
				if child.resource_id == "wood":
					_arvores.append(child)
				elif child.resource_id == "stone":
					_pedras.append(child)

		print("Arvores: ", _arvores.size(), " Pedras: ", _pedras.size())
		if _arvores.size() < 10:
			push_error("FAIL: menos de 10 arvores no mapa: " + str(_arvores.size()))
			quit(1)
		if _pedras.size() < 6:
			push_error("FAIL: menos de 6 pedras no mapa: " + str(_pedras.size()))
			quit(1)
		print("PASS: Teste 1 - Mapa tem >= 10 arvores e >= 6 pedras")

		# Nao sobrepor: recursos afastados do Espirito e uns dos outros
		var personagens = [_main.get_node("Player")]  # comeco so com o Espirito, sem Guardiao
		var todos_recursos = _arvores + _pedras
		for r in todos_recursos:
			for p in personagens:
				if r.global_position.distance_to(p.global_position) < 80.0:
					push_error("FAIL: Recurso nasceu sobre personagem: " + r.name)
					quit(1)
		for i in range(todos_recursos.size()):
			for j in range(i + 1, todos_recursos.size()):
				if todos_recursos[i].global_position.distance_to(todos_recursos[j].global_position) < 80.0:
					push_error("FAIL: Recursos nasceram sobrepostos: " + todos_recursos[i].name + " e " + todos_recursos[j].name)
					quit(1)
		print("PASS: Teste 2 - Recursos nao nascem sobre personagem nem sobre outro recurso")

		# Renascimento: esgota uma arvore, ela some e renasce no mesmo lugar apos o tempo dos dados
		_alvo = _arvores[0]
		_pos_original = _alvo.global_position
		_alvo.definition.tempo_regen = 2.0 # acelera para o teste
		var colhido = _alvo.coletar(1000)
		if colhido <= 0:
			push_error("FAIL: Nao conseguiu coletar a arvore")
			quit(1)

		_test_stage = 2
		_tempo_acumulado = 0.0

	elif _test_stage == 2:
		if _tempo_acumulado >= 0.5:
			_tempo_acumulado = 0.0
			if _alvo.quantidade_restante != 0:
				push_error("FAIL: Arvore nao esgotou apos coleta: " + str(_alvo.quantidade_restante))
				quit(1)
			var visual = _alvo.get_node_or_null("ResourceVisual")
			if visual and visual.visible:
				push_error("FAIL: Visual do recurso esgotado nao foi escondido")
				quit(1)
			print("PASS: Teste 3a - Recurso esgotado fica indisponivel")
			_test_stage = 3
			_tempo_acumulado = 0.0

	elif _test_stage == 3:
		if _tempo_acumulado >= 3.0:
			_tempo_acumulado = 0.0
			if _alvo.quantidade_restante != _alvo.definition.quantidade_maxima:
				push_error("FAIL: Recurso nao renasceu com quantidade dos dados: " + str(_alvo.quantidade_restante))
				quit(1)
			if _alvo.global_position.distance_to(_pos_original) > 0.001:
				push_error("FAIL: Recurso nao renasceu no mesmo lugar")
				quit(1)
			print("PASS: Teste 3b - Recurso renasceu no mesmo lugar com quantidade dos dados")

			# Dois Guardioes nao escolhem o mesmo recurso havendo outro livre
			var script_guardiao = preload("res://scripts/core/worker.gd")
			var w1 = script_guardiao.new()
			w1.name = "GuardiaoTeste1"
			w1.global_position = Vector2(1883, 1920)
			_main.add_child(w1)
			var w2 = script_guardiao.new()
			w2.name = "GuardiaoTeste2"
			w2.global_position = Vector2(1957, 1920)
			_main.add_child(w2)
			w1._procurar_recurso()
			w2._procurar_recurso()
			if w1._alvo_recurso == null or w2._alvo_recurso == null:
				push_error("FAIL: Guardioes nao encontraram recurso livre")
				quit(1)
			if w1._alvo_recurso == w2._alvo_recurso:
				push_error("FAIL: Dois Guardioes visam o mesmo recurso havendo outro livre")
				quit(1)
			print("PASS: Teste 4 - Dois Guardioes nao escolhem o mesmo recurso havendo outro livre")

			print("\n=== TODOS OS TESTES DE RECURSOS PASSARAM ===")
			quit(0)

	return false
