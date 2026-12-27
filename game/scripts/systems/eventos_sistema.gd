extends Node
class_name EventosSystem

## Eventos da floresta antiga (dados .tres): chuva de Essencia,
## invasao das sombras, mercador errante, festival da chama e
## eclipse. Um de tempos em tempos; efeito real enquanto dura.

signal aviso_exibido(mensagem: String)

const IDS := ["chuva_essencia", "invasao_noturna", "mercador_visitante", "festival_chama", "eclipse"]

var definicoes: Dictionary = {}
var _ativo_id: String = ""
var _tempo_restante: float = 0.0
var _timer_proximo: float = 150.0
var _indice: int = 0
var _timer_essencia: float = 0.0

func _init() -> void:
	for id_evento in IDS:
		var def = load("res://scripts/data/evento_" + id_evento + ".tres")
		if def:
			definicoes[id_evento] = def

func ativo(id_evento: String = "") -> bool:
	if id_evento == "":
		return _ativo_id != ""
	return _ativo_id == id_evento and _tempo_restante > 0.0

func nome_ativo() -> String:
	if _ativo_id == "" or not definicoes.has(_ativo_id):
		return ""
	return definicoes[_ativo_id].nome + " (" + str(int(ceil(_tempo_restante))) + "s)"

func disparar(id_evento: String) -> bool:
	if not definicoes.has(id_evento):
		return false
	var def = definicoes[id_evento]
	_ativo_id = id_evento
	_tempo_restante = def.duracao
	_timer_essencia = 0.0
	var main = get_parent()
	var inventario = main.get_node_or_null("InventarioSystem") if main else null
	var player = main.get_node_or_null("Player") if main else null
	match id_evento:
		"chuva_essencia":
			if inventario:
				for i in range(3):
					inventario.dropar_recompensa("essencia", 1, "evento")
		"invasao_noturna":
			var inimigos = main.get_node_or_null("InimigosSystem") if main else null
			if inimigos and player:
				# A Clareira e segura: a invasao espera do outro lado das pontes.
				var ilha = preload("res://scripts/systems/ilha_sistema.gd").lado(player.global_position)
				var base = player.global_position
				if ilha <= 0:
					base = Vector2(3200, 1920)  # Bosque do Ferro, alem da Ponte de Raizes
				var tipos = ["aranha_sombra", "morcego_sombra", "cogumelo_ambulante"]
				for i in tipos.size():
					inimigos.spawn_inimigo(base + Vector2(260 - i * 40, -180 + i * 120), tipos[i])
		"festival_chama":
			if player:
				player.folego = player.folego_maximo()
				player.vida = player.vida_maxima
	emit_signal("aviso_exibido", "Evento: " + def.nome + " - " + def.descricao)
	return true

## Mercador errante: troca 5 Comida por 2 Cristal enquanto acampado.
func interagir_mercador() -> bool:
	if not ativo("mercador_visitante"):
		emit_signal("aviso_exibido", "Nenhum mercador na Clareira agora.")
		return false
	var inventario = get_node_or_null("/root/Main/InventarioSystem")
	if not inventario or inventario.consultar("comida") < 5:
		emit_signal("aviso_exibido", "Mercador Errante: troco 5 Comida por 2 Cristal.")
		return false
	inventario.remover("comida", 5)
	inventario.dropar_recompensa("cristal", 2, "mercador")
	emit_signal("aviso_exibido", "Mercador Errante: troca feita! +2 Cristal")
	return true

func _process(delta: float) -> void:
	if _ativo_id != "":
		_tempo_restante -= delta
		if _ativo_id == "chuva_essencia":
			_timer_essencia += delta
			if _timer_essencia >= 5.0:
				_timer_essencia = 0.0
				var inventario = get_node_or_null("/root/Main/InventarioSystem")
				if inventario:
					inventario.dropar_recompensa("essencia", 1, "evento")
		if _tempo_restante <= 0.0:
			_ativo_id = ""
			_timer_proximo = 180.0
	else:
		_timer_proximo -= delta
		if _timer_proximo <= 0.0:
			disparar(IDS[_indice % IDS.size()])
			_indice += 1

func zerar() -> void:
	_ativo_id = ""
	_tempo_restante = 0.0
	_timer_proximo = 150.0
	_indice = 0
