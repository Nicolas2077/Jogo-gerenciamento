extends Node

## Criaturas da floresta: com Comedouro construido, bichinhos
## aparecem na Clareira (2 por Comedouro, maximo 4), coletam,
## comem do Comedouro e produzem Adubo para a Horta.

signal aviso_exibido(mensagem: String)

const ESPECIES := [
	{"especie": "esquilo", "nome": "Esquilo da Clareira"},
	{"especie": "tatu", "nome": "Tatu de Musgo"},
]

var _timer: float = 0.0

func criaturas() -> Array:
	return get_tree().get_nodes_in_group("criaturas").filter(
		func(c): return is_instance_valid(c) and not c.is_queued_for_deletion())

func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 1.5
		garantir_criaturas()

func _comedouros() -> Array:
	var resultado: Array = []
	var main = get_parent()
	if not main:
		return resultado
	for c in main.get_children():
		if c.get("building_id") == "comedouro" and not c.is_queued_for_deletion():
			resultado.append(c)
	return resultado

func garantir_criaturas() -> int:
	var comedouros = _comedouros()
	if comedouros.is_empty():
		return 0
	var desejado = mini(comedouros.size() * 2, 4)
	var atuais = criaturas()
	var criadas = 0
	while atuais.size() + criadas < desejado:
		var indice = atuais.size() + criadas
		var comedouro = comedouros[indice % comedouros.size()]
		criar_criatura(ESPECIES[indice % ESPECIES.size()], comedouro.global_position + Vector2(70 + indice * 36, 56))
		criadas += 1
	if criadas > 0:
		emit_signal("aviso_exibido", "Criaturas da floresta chegaram ao Comedouro! Elas coletam, comem e produzem Adubo para a Horta.")
	return criadas

func criar_criatura(def_especie: Dictionary, pos: Vector2):
	var criatura = preload("res://scripts/core/criatura.gd").new()
	criatura.especie = str(def_especie["especie"])
	criatura.nome_criatura = str(def_especie["nome"])
	criatura.name = "Criatura_" + criatura.especie + "_" + str(criaturas().size() + 1)
	criatura.global_position = pos
	get_parent().add_child(criatura)
	return criatura

func restaurar(dados: Array) -> void:
	for criatura in criaturas():
		criatura.queue_free()
	for dado in dados:
		var def_especie = {"especie": str(dado.get("especie", "esquilo")),
			"nome": str(dado.get("nome", "Esquilo da Clareira"))}
		var criatura = criar_criatura(def_especie,
			Vector2(float(dado.get("x", 640.0)), float(dado.get("y", 460.0))))
		criatura.fome = float(dado.get("fome", 80.0))
		criatura.vida = int(dado.get("vida", criatura.vida_maxima))

func zerar() -> void:
	for criatura in criaturas():
		criatura.queue_free()
