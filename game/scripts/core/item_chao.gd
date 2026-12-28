extends Node2D
const _Icone = preload("res://scripts/visuals/icon_desenhado.gd")

## Item fisico dropado no chao: coleta manual, Luma, Guardiao,
## inimigo e producao sempre passam por aqui antes da mochila.
## Fica visivel um instante (nunca some no mesmo frame em que cai);
## auto-coleta ligada pega ao encostar, respeitando a mochila;
## desligada, so pega com [E] pelo balaozinho contextual.
var item_id: String = ""
var quantidade: int = 1
var origem: String = ""
var reservado_para: Node = null
var idade: float = 0.0

var _timer_redesenho: float = 0.0
var _cooldown_aviso: float = 0.0
var _perto_do_jogador: bool = false

const TEMPO_VISIVEL_ANTES_AUTO := 0.9
const RAIO_AUTO_COLETA := 72.0
const RAIO_PEGAR_AUTO := 30.0

const _NOMES := {"wood": "Madeira", "stone": "Pedra", "comida": "Comida",
	"ferro": "Ferro", "tabua": "Tábua", "essencia": "Essência",
	"cristal": "Cristal", "resina": "Resina", "ferramenta": "Ferramenta",
	"peca_robo": "Coração de Madeira", "gelo_eterno": "Gelo Eterno",
	"obsidiana": "Obsidiana", "essencia_concentrada": "Essência Concentrada",
	"mel": "Mel", "cogumelo": "Cogumelo", "fibra": "Fibra",
	"argila": "Argila", "vidro": "Vidro", "carvao": "Carvão",
	"ouro": "Ouro", "prata": "Prata", "perola": "Pérola", "erva": "Erva Medicinal", "erva_medicinal": "Erva Medicinal",
	"semente": "Semente", "flor_luminosa": "Flor Luminosa", "osso": "Osso",
	"couro_casca": "Couro de Casca", "ambar": "Âmbar", "sal": "Sal",
	"agua_pura": "Água Pura", "areia": "Areia", "adubo": "Adubo da Floresta", "orvalho_dourado": "Orvalho Dourado", "lingote_coracao": "Lingote do Coração"}

func nome_item() -> String:
	if _NOMES.has(item_id):
		return str(_NOMES[item_id])
	# Nunca mostra id cru no chao.
	return item_id.replace("_", " ").capitalize()

func _ready() -> void:
	add_to_group("itens_chao")
	z_index = 6
	queue_redraw()

func reservado() -> bool:
	return reservado_para != null and is_instance_valid(reservado_para)

func liberar_reserva() -> void:
	reservado_para = null
	queue_redraw()

func _process(delta: float) -> void:
	idade += delta
	_cooldown_aviso = maxf(_cooldown_aviso - delta, 0.0)
	_timer_redesenho -= delta
	var main = get_parent()
	if not main:
		return
	var inv = main.get_node_or_null("InventarioSystem")
	var player = main.get_node_or_null("Player")
	var perto = false
	if player and is_instance_valid(player):
		var distancia = global_position.distance_to(player.global_position)
		perto = distancia < 150.0
		# Drop reservado e do Guardiao que coletou: a auto-coleta do
		# Espirito nao rouba o item que ele vai carregar ate o Celeiro.
		if inv and inv.auto_coleta() and not reservado() and idade >= TEMPO_VISIVEL_ANTES_AUTO:
			if distancia < RAIO_AUTO_COLETA:
				if not inv.pode_pegar(item_id):
					if _cooldown_aviso <= 0.0:
						_cooldown_aviso = 2.5
						inv.emit_signal("mochila_cheia", item_id)
				elif distancia <= RAIO_PEGAR_AUTO:
					if inv.pegar(item_id, quantidade):
						queue_free()
						return
				else:
					# Ima suave: o drop desliza ate a chama e entra.
					global_position = global_position.move_toward(player.global_position, 260.0 * delta)
	# Nome so no drop MAIS PROXIMO do jogador: nada de rotulo sobreposto.
	var mostrar_nome = false
	if player and is_instance_valid(player) and not reservado():
		var minha = global_position.distance_to(player.global_position)
		if minha < 120.0:
			mostrar_nome = true
			for outro in get_tree().get_nodes_in_group("itens_chao"):
				if outro != self and is_instance_valid(outro) and not outro.reservado() and outro.global_position.distance_to(player.global_position) < minha - 1.0:
					mostrar_nome = false
					break
	if mostrar_nome != _perto_do_jogador:
		_perto_do_jogador = mostrar_nome
		queue_redraw()
	elif _timer_redesenho <= 0.0:
		_timer_redesenho = 0.083
		if get_viewport_rect().grow(160.0).has_point(get_canvas_transform() * global_position):
			queue_redraw()

func _cor_item() -> Color:
	var cores = {"wood": Color(0.55, 0.38, 0.2), "stone": Color(0.6, 0.6, 0.65),
		"essencia": Color(0.55, 0.9, 0.75), "essencia_concentrada": Color(0.35, 0.95, 0.8),
		"cristal": Color(0.65, 0.8, 1.0), "comida": Color(0.9, 0.45, 0.3),
		"ferro": Color(0.75, 0.6, 0.5), "tabua": Color(0.8, 0.62, 0.38),
		"mel": Color(0.95, 0.75, 0.25), "cogumelo": Color(0.85, 0.4, 0.35),
		"gelo_eterno": Color(0.75, 0.92, 1.0), "obsidiana": Color(0.25, 0.2, 0.35),
		"ouro": Color(0.95, 0.8, 0.3), "prata": Color(0.85, 0.88, 0.92)}
	return cores.get(item_id, Color(0.95, 0.8, 0.4))

func _draw() -> void:
	var cor = _cor_item()
	var contorno = Color(0.25, 0.18, 0.1, 1)
	# Pulo ao cair + flutuacao suave: o olho pega o drop na hora.
	var pulo = 0.0
	if idade < 0.45:
		pulo = -sin(idade / 0.45 * PI) * 16.0
	var bob = sin(idade * 4.0) * 2.0
	var centro = Vector2(0, pulo + bob)
	draw_circle(Vector2(0, 10), 13, Color(0, 0, 0, 0.28))
	draw_circle(centro, 17, Color(1.0, 0.95, 0.6, 0.22))
	_Icone.desenhar_item(self, item_id, centro, 1.0)
	# Nome + quantidade ao chegar perto; prompt quando da pra pegar.
	if _perto_do_jogador and not reservado():
		var fonte = ThemeDB.fallback_font
		var texto = nome_item() + " x" + str(quantidade)
		var largura = texto.length() * 5.6 + 14.0
		var caixa = Rect2(-largura / 2.0, -42, largura, 18)
		draw_rect(caixa, Color(0.12, 0.2, 0.14, 0.85))
		draw_string(fonte, Vector2(-largura / 2.0 + 7, -29), texto,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.97, 0.88, 1))
