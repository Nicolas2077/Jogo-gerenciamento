extends CanvasLayer
class_name ClimaSystem

## Clima e estacoes da floresta antiga: chuva de tempos em tempos
## (Horta rapida, chama molhada gasta Folego) e 4 estacoes de
## 3 dias cada, cada uma mexendo em coleta, Horta, Folego e na
## chance de chuva, com veu de cor discreto sobre o mundo.
## Primavera: coleta e Horta rapidas. Verao: Folego rende, pouca
## chuva. Outono: coleta farta, Horta lenta. Inverno: tudo lento,
## Folego aperta, chuva vira neve (mesmo veu, mais claro).

@export var intervalo_clima: float = 90.0
@export var duracao_chuva: float = 30.0
@export var chance_chuva: float = 0.45
@export var dias_por_estacao: int = 3

const ESTACOES := [
	{"id": "primavera", "nome": "Primavera", "coleta": 1.2, "horta": 1.4,
		"folego": 1.0, "chuva": 0.55, "veu": Color(0.55, 0.95, 0.6, 0.07)},
	{"id": "verao", "nome": "Verão", "coleta": 1.1, "horta": 1.15,
		"folego": 0.8, "chuva": 0.2, "veu": Color(1.0, 0.85, 0.4, 0.08)},
	{"id": "outono", "nome": "Outono", "coleta": 1.3, "horta": 0.8,
		"folego": 1.05, "chuva": 0.45, "veu": Color(0.95, 0.55, 0.25, 0.09)},
	{"id": "inverno", "nome": "Inverno", "coleta": 0.8, "horta": 0.55,
		"folego": 1.35, "chuva": 0.5, "veu": Color(0.8, 0.9, 1.0, 0.13)},
]

var chovendo: bool = false
var _timer: float = 0.0
var _veu: ColorRect
var _veu_estacao: ColorRect
var _rotulo: Label
var _estacao_indice: int = -1

func _ready() -> void:
	layer = 5
	_veu_estacao = ColorRect.new()
	_veu_estacao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veu_estacao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veu_estacao)
	_veu = ColorRect.new()
	_veu.color = Color(0.35, 0.5, 0.85, 0.16)
	_veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veu.visible = false
	add_child(_veu)
	_rotulo = Label.new()
	_rotulo.position = Vector2(1136, 56)
	_rotulo.add_theme_font_size_override("font_size", 13)
	_rotulo.add_theme_color_override("font_color", Color(1, 0.97, 0.88, 0.9))
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rotulo)
	_timer = intervalo_clima
	_atualizar_estacao(true)

func _process(delta: float) -> void:
	_atualizar_estacao(false)
	_timer -= delta
	if _timer <= 0.0:
		if chovendo:
			parar_chuva()
			_timer = intervalo_clima
		elif randf() < float(estacao_atual()["chuva"]):
			comecar_chuva()
			_timer = duracao_chuva
		else:
			_timer = intervalo_clima

## Estacao pelo dia do ciclo dia/noite (3 dias cada, ano de 12 dias).
func indice_estacao() -> int:
	var dia_noite = get_node_or_null("/root/Main/DiaNoiteSystem")
	var dia = int(dia_noite.dia) if dia_noite else 1
	return int((dia - 1) / maxi(dias_por_estacao, 1)) % ESTACOES.size()

func estacao_atual() -> Dictionary:
	return ESTACOES[indice_estacao()]

func nome_estacao() -> String:
	return str(estacao_atual()["nome"])

## Multiplicadores reais usados por coleta/Horta/Folego.
func mult_coleta() -> float:
	return float(estacao_atual()["coleta"])

func mult_horta() -> float:
	return float(estacao_atual()["horta"])

func mult_folego() -> float:
	return float(estacao_atual()["folego"])

func _atualizar_estacao(forcar: bool) -> void:
	var indice = indice_estacao()
	if indice == _estacao_indice and not forcar:
		return
	var primeira = _estacao_indice < 0
	_estacao_indice = indice
	var estacao = ESTACOES[indice]
	if _veu_estacao:
		_veu_estacao.color = estacao["veu"]
	_atualizar_rotulo()
	if not primeira:
		var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
		if construcao:
			construcao.emit_signal("aviso_exibido", "Nova estação: " + str(estacao["nome"]) + " chegou à floresta.")

func _atualizar_rotulo() -> void:
	if not _rotulo:
		return
	var texto = nome_estacao()
	if chovendo:
		texto += " · Neve" if str(estacao_atual()["id"]) == "inverno" else " · Chuva"
	_rotulo.text = texto

func comecar_chuva() -> void:
	chovendo = true
	_veu.visible = true
	_veu.color = Color(0.9, 0.95, 1.0, 0.2) if str(estacao_atual()["id"]) == "inverno" else Color(0.35, 0.5, 0.85, 0.16)
	_atualizar_rotulo()
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	if construcao:
		construcao.emit_signal("aviso_exibido", "Começou a nevar!" if str(estacao_atual()["id"]) == "inverno" else "Começou a chover!")

func parar_chuva() -> void:
	chovendo = false
	_veu.visible = false
	_atualizar_rotulo()
