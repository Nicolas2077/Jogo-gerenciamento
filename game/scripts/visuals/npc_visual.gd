extends Node2D

## NPC da floresta antiga: visual proprio por papel, nome sobre a
## cabeca, "!" quando tem missao e fala ambiente curta ao passar
## perto. Clique nele (perto) abre a caixa de dialogo.

@export var npc_id: String = "mercador_errante"

var _def = null
var _tempo: float = 0.0
var _indice_ambiente: int = 0
var _timer_redesenho: float = 0.0

## Performance: redesenhar so na tela e em ritmo de animacao (12 fps),
## nao todo frame. Fora da tela o visual fica congelado sem custo.
func _redesenhar_se_visivel(delta: float, intervalo: float = 0.083) -> void:
	_timer_redesenho -= delta
	if _timer_redesenho > 0.0:
		return
	_timer_redesenho = intervalo
	var tela = get_viewport_rect().grow(160.0)
	if tela.has_point(get_canvas_transform() * global_position):
		queue_redraw()


func _ready() -> void:
	add_to_group("npcs")
	_def = load("res://scripts/data/npc_" + npc_id + ".tres")

func _process(delta: float) -> void:
	_tempo += delta
	_redesenhar_se_visivel(delta)

func _fala_ambiente() -> String:
	if not _def or _def.falas_ambiente.is_empty():
		return ""
	var main = get_tree().get_root().find_child("Main", true, false)
	var player = main.get_node_or_null("Player") if main else null
	if not player or global_position.distance_to(player.global_position) > 150.0:
		return ""
	# Um balao por vez: so o NPC mais proximo do jogador fala.
	for outro in get_tree().get_nodes_in_group("npcs"):
		if outro != self and is_instance_valid(outro) and outro.global_position.distance_to(player.global_position) < global_position.distance_to(player.global_position) - 1.0:
			return ""
	var ciclo = int(_tempo / 14.0)
	if fmod(_tempo, 14.0) > 2.4:
		return ""
	return _def.falas_ambiente[ciclo % _def.falas_ambiente.size()]

func _tem_missao() -> bool:
	var dialogo = get_node_or_null("/root/Main/DialogoSystem")
	if not dialogo:
		return false
	if npc_id == "arvore_ancia":
		var missoes = get_node_or_null("/root/Main/MissoesSystem")
		return missoes != null and missoes.missao_atual() != null
	if npc_id == "mercador_errante":
		return true
	return dialogo.estado_npc(npc_id) < 2

func _draw() -> void:
	var cor = _def.cor if _def else Color.WHITE
	var bob = sin(_tempo * 2.2) * 1.5
	draw_circle(Vector2(0, 18), 15, Color(0, 0, 0, 0.3))
	match npc_id:
		"arvore_ancia":
			# Tronco antigo com rosto, copa verde e olhos de Essencia.
			draw_rect(Rect2(-13, -18, 26, 38), Color(0.42, 0.3, 0.18, 1))
			draw_line(Vector2(-13, 20), Vector2(-24, 26), Color(0.42, 0.3, 0.18), 6.0)
			draw_line(Vector2(13, 20), Vector2(24, 26), Color(0.42, 0.3, 0.18), 6.0)
			draw_circle(Vector2(0, -34 + bob), 30, Color(0.2, 0.55, 0.25, 1))
			draw_circle(Vector2(-24, -24 + bob), 20, Color(0.25, 0.62, 0.3, 1))
			draw_circle(Vector2(24, -24 + bob), 20, Color(0.25, 0.62, 0.3, 1))
			draw_circle(Vector2(-6, -8), 3.5, Color(0.5, 1.0, 0.85, 1))
			draw_circle(Vector2(6, -8), 3.5, Color(0.5, 1.0, 0.85, 1))
			draw_arc(Vector2(0, 2), 7, 0.15 * PI, 0.85 * PI, 12, Color(0.25, 0.18, 0.1), 2.5)
			for p in [Vector2(-18, -40), Vector2(14, -48), Vector2(26, -30)]:
				draw_circle(p + Vector2(0, bob), 3, Color(1.0, 0.85, 0.4, 1))
		"mercador_errante":
			# Tapete, saco de trocas e chapeu largo.
			draw_rect(Rect2(-26, 12, 52, 10), Color(0.7, 0.3, 0.35, 1))
			draw_rect(Rect2(-10, -8 + bob, 20, 26), cor)
			draw_circle(Vector2(0, -18 + bob), 9, Color(0.95, 0.8, 0.62, 1))
			draw_rect(Rect2(-16, -28 + bob, 32, 5), Color(0.55, 0.4, 0.2, 1))
			draw_circle(Vector2(20, 6), 10, Color(0.6, 0.45, 0.3, 1))
			draw_circle(Vector2(20, 2), 3, Color(0.65, 0.5, 0.95, 1))
		"ferreiro_casca":
			# Avental de casca, martelo e bigorna.
			draw_rect(Rect2(-11, -8 + bob, 22, 28), Color(0.45, 0.32, 0.2, 1))
			draw_circle(Vector2(0, -18 + bob), 9, Color(0.9, 0.72, 0.55, 1))
			draw_rect(Rect2(-11, -26 + bob, 22, 6), Color(0.3, 0.22, 0.15, 1))
			draw_line(Vector2(12, -2 + bob), Vector2(24, -16 + bob), Color(0.4, 0.28, 0.16), 4.0)
			draw_rect(Rect2(18, -22 + bob, 14, 8), Color(0.62, 0.65, 0.7, 1))
			draw_rect(Rect2(-28, 8, 20, 8), Color(0.4, 0.42, 0.48, 1))
			draw_circle(Vector2(-18, 4), 3, Color(1.0, 0.6, 0.25, 1))
		"pescadora_lago":
			# Vestido azul, vara de pesca e balde.
			draw_colored_polygon(PackedVector2Array([Vector2(-12, 20), Vector2(12, 20), Vector2(6, -10 + bob), Vector2(-6, -10 + bob)]), cor)
			draw_circle(Vector2(0, -18 + bob), 9, Color(0.95, 0.8, 0.62, 1))
			draw_arc(Vector2(0, -20 + bob), 11, PI, TAU, 12, Color(0.9, 0.85, 0.55), 5.0)
			draw_line(Vector2(10, 0 + bob), Vector2(34, -26 + bob), Color(0.45, 0.32, 0.18), 3.0)
			draw_line(Vector2(34, -26 + bob), Vector2(34, 6), Color(0.9, 0.95, 1.0, 0.8), 1.5)
			draw_rect(Rect2(-26, 8, 14, 12), Color(0.55, 0.6, 0.65, 1))
		"curandeira_flores":
			# Manto rosa, flores no cabelo e frasco de pocao.
			draw_colored_polygon(PackedVector2Array([Vector2(-13, 20), Vector2(13, 20), Vector2(7, -10 + bob), Vector2(-7, -10 + bob)]), cor)
			draw_circle(Vector2(0, -18 + bob), 9, Color(0.97, 0.85, 0.7, 1))
			for p in [Vector2(-9, -24), Vector2(0, -28), Vector2(9, -24)]:
				draw_circle(p + Vector2(0, bob), 4, Color(1.0, 0.75, 0.85, 1))
				draw_circle(p + Vector2(0, bob), 1.8, Color(1.0, 0.9, 0.4, 1))
			draw_circle(Vector2(16, 2 + bob), 6, Color(0.9, 0.35, 0.45, 0.95))
			draw_rect(Rect2(14, -8 + bob, 4, 6), Color(0.6, 0.45, 0.3, 1))
		_:
			draw_rect(Rect2(-10, -8 + bob, 20, 26), cor)
			draw_circle(Vector2(0, -18 + bob), 9, Color(0.95, 0.8, 0.62, 1))
	if npc_id != "arvore_ancia":
		# Olhinhos, bochechas e contorno da cabeca: leitura fofa padrao.
		draw_arc(Vector2(0, -18 + bob), 9.5, 0, TAU, 20, Color(0.3, 0.2, 0.12, 0.9), 1.8)
		draw_circle(Vector2(-3.5, -18 + bob), 1.7, Color(0.15, 0.12, 0.1, 1))
		draw_circle(Vector2(3.5, -18 + bob), 1.7, Color(0.15, 0.12, 0.1, 1))
		draw_circle(Vector2(-6.5, -14.5 + bob), 2.4, Color(1.0, 0.65, 0.6, 0.7))
		draw_circle(Vector2(6.5, -14.5 + bob), 2.4, Color(1.0, 0.65, 0.6, 0.7))
		draw_arc(Vector2(0, -15 + bob), 3.2, 0.15 * PI, 0.85 * PI, 10, Color(0.4, 0.25, 0.15, 1), 1.6)
	# Nome + "!" de missao + fala ambiente
	var fonte = ThemeDB.fallback_font
	var nome = _def.nome if _def else npc_id
	# Nome so de perto: longe, tela limpa como no video.
	var main_nome = get_tree().get_root().find_child("Main", true, false)
	var player_nome = main_nome.get_node_or_null("Player") if main_nome else null
	if player_nome and global_position.distance_to(player_nome.global_position) < 150.0:
		draw_string(fonte, Vector2(-60, -58), nome, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 0.97, 0.88, 1))
	if _tem_missao():
		draw_string(fonte, Vector2(-4, -70 + bob), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 26, Color(1, 0.85, 0.2, 1))
	var ambiente = _fala_ambiente()
	if ambiente != "":
		var largura = maxf(100.0, ambiente.length() * 5.6)
		draw_rect(Rect2(-largura / 2, -92, largura, 20), Color(0.12, 0.2, 0.14, 0.85))
		draw_string(fonte, Vector2(-largura / 2, -78), ambiente, HORIZONTAL_ALIGNMENT_CENTER, largura, 11, Color(1, 0.97, 0.88, 1))
