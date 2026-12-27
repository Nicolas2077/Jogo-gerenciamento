extends CanvasModulate
class_name DiaNoiteSystem

## Ciclo dia/noite: a luz do mundo escurece a noite.
## A noite os inimigos surgem mais e mais fortes (InimigosSystem).

@export var duracao_ciclo: float = 240.0  # segundos por dia inteiro
@export var fracao_dia: float = 0.65

var tempo: float = 0.0  # 0..duracao_ciclo, comeca de manha
var dia: int = 1

func _ready() -> void:
	tempo = duracao_ciclo * 0.1
	_atualizar()

func _process(delta: float) -> void:
	tempo += delta
	if tempo >= duracao_ciclo:
		tempo = fmod(tempo, duracao_ciclo)
		dia += 1
	_atualizar()

func eh_noite() -> bool:
	return tempo >= duracao_ciclo * fracao_dia

func nome_periodo() -> String:
	var f = tempo / duracao_ciclo
	if f < 0.5:
		return "Dia"
	if f < fracao_dia:
		return "Entardecer"
	return "Noite"

func definir_noite() -> void:
	tempo = duracao_ciclo * 0.8
	_atualizar()

func definir_dia() -> void:
	tempo = duracao_ciclo * 0.1
	_atualizar()

func _atualizar() -> void:
	var f = tempo / duracao_ciclo
	if f < 0.5:
		color = Color(1, 1, 1)
	elif f < fracao_dia:
		var t = (f - 0.5) / (fracao_dia - 0.5)
		color = Color(1, 1, 1).lerp(Color(1.0, 0.72, 0.52), t)  # entardecer quente
	else:
		var t = (f - fracao_dia) / (1.0 - fracao_dia)
		var escuro = Color(0.42, 0.48, 0.78)  # noite azul suave, sem apagar o mundo
		color = escuro.lerp(Color(1, 1, 1), smoothstep(0.85, 1.0, t))
