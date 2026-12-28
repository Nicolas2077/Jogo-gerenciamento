extends Node
class_name InimigosSystem
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

## Sombras da floresta antiga por bosque: cada bosque tem sua
## sombra principal e variantes. Surgem ao pisar no bosque e de
## tempos em tempos onde a chama esta.

@export var intervalo_surgimento: float = 60.0
@export var primeiro_surgimento: float = 45.0
@export var maximo_inimigos: int = 14

const TIPOS_POR_ILHA := ["gosma_ferro", "gosma_ferro", "guardiao_cristal", "lobo_gelo", "golem_vulcao", "sombra_coracao", "coruja_amanhecer"]
const VARIANTES_POR_ILHA := [
	["cogumelo_ambulante", "aranha_sombra"],
	["javali_corrompido", "morcego_sombra", "aranha_sombra"],
	["corvo_sombra", "sapo_venenoso", "aranha_sombra"],
	["lobo_alfa", "morcego_sombra", "corvo_sombra"],
	["elemental_cinzas", "sapo_venenoso", "javali_corrompido"],
	["elemental_cinzas", "corvo_sombra", "morcego_sombra"],
	["corvo_sombra", "javali_corrompido", "aranha_sombra"],
]
const CENTROS_ILHAS := [Vector2(1920, 1920), Vector2(3200, 1920), Vector2(2560, 3028), Vector2(1280, 3028), Vector2(640, 1920), Vector2(1280, 812), Vector2(2560, 812)]

var _timer: float = 0.0
var _contador: int = 0
var _ilhas_visitadas: Dictionary = {}
var _chefe_spawnado: bool = false
var _chefe_final_spawnado: bool = false
var _chefe_amanhecer_spawnado: bool = false

func _ready() -> void:
	_timer = primeiro_surgimento

func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		var dia_noite = get_node_or_null("/root/Main/DiaNoiteSystem")
		var noite = dia_noite != null and dia_noite.eh_noite()
		_timer = intervalo_surgimento * (0.45 if noite else 1.0)
		surgir()
	_verificar_ilhas()

func _verificar_ilhas() -> void:
	var main = get_parent()
	if not main:
		return
	var player = main.get_node_or_null("Player")
	if not player:
		return
	var ilha = IlhaSystemScript.lado(player.global_position)
	if ilha >= 1 and not _ilhas_visitadas.has(ilha):
		_ilhas_visitadas[ilha] = true
		spawn_da_ilha(ilha, CENTROS_ILHAS[ilha] + Vector2(-220, -140))
		spawn_da_ilha(ilha, CENTROS_ILHAS[ilha] + Vector2(220, 140), 0)
		var construcao = main.get_node_or_null("ConstrucaoSystem")
		if construcao:
			construcao.emit_signal("aviso_exibido", "Voce chegou: " + IlhaSystemScript.nome_ilha(ilha) + "!")
	if ilha == 2 and not _chefe_spawnado:
		var inventario = main.get_node_or_null("InventarioSystem")
		if inventario and inventario.consultar("chefe_derrotado") > 0:
			_chefe_spawnado = true
		else:
			_chefe_spawnado = true
			var chefe = spawn_da_ilha(2, CENTROS_ILHAS[2])
			if chefe:
				chefe.eh_chefe = true
				chefe.vida_maxima = 150
				chefe.vida = 150
				chefe.dano = 12
				chefe.speed = 75.0
				chefe.scale = Vector2(1.8, 1.8)
				var construcao2 = main.get_node_or_null("ConstrucaoSystem")
				if construcao2:
					construcao2.emit_signal("aviso_exibido", "O SENTINELA CORROMPIDO do Bosque do Cristal despertou!")
	if ilha == 5 and not _chefe_final_spawnado:
		var inventario2 = main.get_node_or_null("InventarioSystem")
		if inventario2 and inventario2.consultar("chefe_final_derrotado") > 0:
			_chefe_final_spawnado = true
		else:
			_chefe_final_spawnado = true
			var chefe_final = spawn_da_ilha(5, CENTROS_ILHAS[5])
			if chefe_final:
				chefe_final.eh_chefe = true
				chefe_final.vida_maxima = 320
				chefe_final.vida = 320
				chefe_final.dano = 18
				chefe_final.speed = 95.0
				chefe_final.scale = Vector2(2.2, 2.2)
				chefe_final.set_meta("chefe_final", true)
				var construcao3 = main.get_node_or_null("ConstrucaoSystem")
				if construcao3:
					construcao3.emit_signal("aviso_exibido", "A SOMBRA DO CORACAO despertou! Ela quer apagar sua chama!")

	if ilha == 6 and not _chefe_amanhecer_spawnado:
		var inventario3 = main.get_node_or_null("InventarioSystem")
		_chefe_amanhecer_spawnado = true
		if not inventario3 or inventario3.consultar("chefe_amanhecer_derrotado") <= 0:
			var coruja = spawn_da_ilha(6, CENTROS_ILHAS[6])
			if coruja:
				coruja.eh_chefe = true
				coruja.vida_maxima = 260
				coruja.vida = 260
				coruja.dano = 16
				coruja.speed = 125.0
				coruja.scale = Vector2(2.0, 2.0)
				coruja.set_meta("chefe_amanhecer", true)
				var construcao4 = main.get_node_or_null("ConstrucaoSystem")
				if construcao4:
					construcao4.emit_signal("aviso_exibido", "A CORUJA DO AMANHECER guarda o Orvalho Dourado!")

func surgir() -> Node2D:
	var main = get_parent()
	var player = main.get_node_or_null("Player") if main else null
	var ilha = IlhaSystemScript.lado(player.global_position) if player else 0
	if ilha <= 0:
		return null  # Clareira/vila sem inimigos: so nas outras ilhas
	var centro = CENTROS_ILHAS[ilha]
	var pos = centro + Vector2(-300 if _contador % 2 == 0 else 300, -220 if _contador % 3 == 0 else 220)
	var bosque = ilha
	# Rotaciona principal e variantes: a floresta nunca manda a mesma sombra.
	if _contador % 2 == 1:
		return spawn_da_ilha(bosque, pos, _contador)
	return spawn_da_ilha(bosque, pos)

func spawn_da_ilha(ilha: int, pos: Vector2, variante: int = -1) -> Node2D:
	var indice = clampi(ilha, 0, TIPOS_POR_ILHA.size() - 1)
	var tipo = TIPOS_POR_ILHA[indice]
	if variante >= 0:
		var variantes = VARIANTES_POR_ILHA[indice]
		tipo = variantes[variante % variantes.size()]
	return spawn_inimigo(pos, tipo)

func spawn_inimigo(pos: Vector2, tipo_id: String = "gosma_ferro") -> Node2D:
	if IlhaSystemScript.lado(pos) <= 0:
		return null  # nenhuma sombra nasce na ilha principal
	var main = get_parent()
	if not main:
		return null
	if get_tree().get_nodes_in_group("inimigos").size() >= maximo_inimigos + 4:
		return null
	var inimigo = preload("res://scripts/core/inimigo.gd").new()
	_contador += 1
	inimigo.name = "Inimigo" + str(_contador)
	inimigo.global_position = pos
	var def = load("res://scripts/data/inimigo_" + tipo_id + ".tres")
	if def:
		inimigo.aplicar_definicao(def)
	var eventos = main.get_node_or_null("EventosSystem")
	if eventos and eventos.ativo("eclipse"):
		inimigo.vida_maxima = int(inimigo.vida_maxima * 1.3)
		inimigo.vida = inimigo.vida_maxima
		inimigo.dano += 2
	var dia_noite = main.get_node_or_null("DiaNoiteSystem")
	if dia_noite and dia_noite.eh_noite():
		inimigo.vida_maxima = int(inimigo.vida_maxima * 1.5)
		inimigo.vida = inimigo.vida_maxima
		inimigo.dano += 3
	main.add_child(inimigo)
	return inimigo
