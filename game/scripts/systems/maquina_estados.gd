extends RefCounted

## Maquina de estados compartilhada dos personagens do Espirito da
## Floresta (Espirito, Luma, Guardioes, criaturas e sombras).
## Sem class_name: quem usa faz preload, nada de depender do cache.
## Cada personagem guarda a sua e chama definir() nas transicoes;
## o historico fica para teste, depuracao e futuras conversas.

const ESTADOS := ["parado", "movendo", "vagando", "perseguindo",
	"coletando", "construindo", "atacando", "fugindo", "esperando",
	"caido", "seguindo", "entregando", "comendo", "descansando",
	"voltando", "carregando"]

var atual: String = "parado"
var anterior: String = ""
var historico: Array[String] = ["parado"]
var tempo_no_estado: float = 0.0

func _init(estado_inicial: String = "parado") -> void:
	if estado_inicial in ESTADOS:
		atual = estado_inicial
		historico = [estado_inicial]

## Transicao: estado desconhecido e recusado; repetir o mesmo
## estado nao polui o historico. Retorna true se mudou.
func definir(novo_estado: String) -> bool:
	if novo_estado not in ESTADOS or novo_estado == atual:
		return false
	anterior = atual
	atual = novo_estado
	tempo_no_estado = 0.0
	historico.append(novo_estado)
	if historico.size() > 40:
		historico.pop_front()
	return true

func avancar(delta: float) -> void:
	tempo_no_estado += delta

func esta_em(estado: String) -> bool:
	return atual == estado

func passou_por(estado: String) -> bool:
	return estado in historico
