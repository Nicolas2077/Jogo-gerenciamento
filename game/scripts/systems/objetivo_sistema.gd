extends Node
class_name ObjetivoSystem

signal objetivo_atualizado(descricao: String, progresso: int, necessario: int)
signal objetivo_concluido(id: String, recompensa: Dictionary)
signal todos_objetivos_concluidos()

var _inventario
var _construcao_sys

var _objetivos: Array = []
var _indice_atual: int = 0
var _progresso: int = 0
var _recompensas_pagas: Array[String] = []
var _ativo: bool = false

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	_construcao_sys = get_node_or_null("/root/Main/ConstrucaoSystem")

	# Conecta sinais dos sistemas existentes
	if _inventario:
		_inventario.mudou.connect(_on_inventario_mudou)
	if _construcao_sys:
		_construcao_sys.construcao_criada.connect(_on_construcao_criada)

	_carregar_objetivos()
	_ativo = true
	_verificar_estado_inicial()

func _carregar_objetivos() -> void:
	# Progressao sem buraco e com sentido no comeco: Espirito + Luma
	# (fadinha) -> falar com a Ancia -> coletar -> Tronco-Celeiro ->
	# Horta -> Comida -> Fogueira -> Ponte -> Ferro -> Serra ->
	# Atelie -> Tronco-Celeiro (logistica) -> Ninho (so agora, Guardiao perto de existir) ->
	# primeiro Guardiao -> bosques em sequencia.
	var ids = [
		"res://scripts/data/objetivo_falar_ancia.tres",
		"res://scripts/data/objetivo_coletar_madeira.tres",
		"res://scripts/data/objetivo_construir_fazenda.tres",
		"res://scripts/data/objetivo_juntar_comida.tres",
		"res://scripts/data/objetivo_contratar_trabalhador.tres",
		"res://scripts/data/objetivo_prog_ponte.tres",
		"res://scripts/data/objetivo_prog_ferro.tres",
		"res://scripts/data/objetivo_prog_serraria.tres",
		"res://scripts/data/objetivo_prog_oficina.tres",
		"res://scripts/data/objetivo_construir_deposito.tres",
		"res://scripts/data/objetivo_construir_casa.tres",
		"res://scripts/data/objetivo_prog_robo.tres",
		"res://scripts/data/objetivo_prog_ponte_cristal.tres",
		"res://scripts/data/objetivo_prog_cristal.tres",
		"res://scripts/data/objetivo_prog_ponte_gelo.tres",
		"res://scripts/data/objetivo_prog_gelo.tres",
		"res://scripts/data/objetivo_prog_ponte_vulcao.tres",
		"res://scripts/data/objetivo_prog_obsidiana.tres",
		"res://scripts/data/objetivo_prog_ponte_coracao.tres",
		"res://scripts/data/objetivo_prog_chefe_final.tres",
	]
	for caminho in ids:
		var def = load(caminho)
		if def:
			_objetivos.append(def)

func _objetivo_atual():
	if _indice_atual < _objetivos.size():
		return _objetivos[_indice_atual]
	return null

func _verificar_estado_inicial() -> void:
	if not _ativo:
		return
	var obj = _objetivo_atual()
	if not obj:
		return
	match obj.tipo:
		"construir_edificio":
			_progresso = _contar_edificios(obj.alvo_id)
		"ter_comida":
			_progresso = _inventario.consultar(obj.alvo_id) if _inventario else 0
		"coletar_recurso":
			_progresso = _inventario.consultar(obj.alvo_id) if _inventario else 0
			if obj.alvo_id == "robo_montado":
				_progresso = maxi(_progresso, get_tree().get_nodes_in_group("workers").size())
	_atualizar_hud()
	_verificar_conclusao()

func _contar_edificios(building_id: String) -> int:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return 0
	var count = 0
	for c in main.get_children():
		if (c.get("building_id") != null) and c.building_id == building_id and not c.is_queued_for_deletion():
			count += 1
	return count

func _on_inventario_mudou(item_id: String, _quantidade: int) -> void:
	if not _ativo:
		return
	var obj = _objetivo_atual()
	if not obj:
		return
	if obj.tipo in ["coletar_recurso", "ter_comida"] and obj.alvo_id == item_id:
		_progresso = _inventario.consultar(item_id)
		_atualizar_hud()
		_verificar_conclusao()

func _on_construcao_criada(id: String, _posicao: Vector2) -> void:
	if not _ativo:
		return
	var obj = _objetivo_atual()
	if not obj:
		return
	if obj.tipo == "construir_edificio" and obj.alvo_id == id:
		_progresso += 1
		_atualizar_hud()
		_verificar_conclusao()

func _verificar_conclusao() -> void:
	var obj = _objetivo_atual()
	if not obj:
		return
	if _progresso >= obj.quantidade:
		_concluir_atual()

func _concluir_atual() -> void:
	var obj = _objetivo_atual()
	if not obj:
		return
	if _recompensas_pagas.has(obj.id):
		return  # Ja foi pago, nao paga de novo

	# Marca como pago ANTES de adicionar ao inventario, para evitar loop
	# (adicionar ao inventario emite 'mudou', que dispara esta mesma funcao)
	_recompensas_pagas.append(obj.id)

	# Paga recompensa uma unica vez
	if _inventario:
		for res_id in obj.recompensa.keys():
			var qtd = obj.recompensa[res_id]
			_inventario.dropar_recompensa(res_id, qtd, "objetivo")

	emit_signal("objetivo_concluido", obj.id, obj.recompensa)

	# Avança para o proximo
	_indice_atual += 1
	_progresso = 0

	var proximo = _objetivo_atual()
	if proximo:
		_ativo = true
		_verificar_estado_inicial()  # Verifica se o proximo ja esta completo
	else:
		_ativo = false
		emit_signal("todos_objetivos_concluidos")

func _atualizar_hud() -> void:
	var obj = _objetivo_atual()
	if not obj:
		return
	emit_signal("objetivo_atualizado", obj.descricao, _progresso, obj.quantidade)

func obter_objetivo_atual() -> Dictionary:
	var obj = _objetivo_atual()
	if not obj:
		return {}
	return {
		"id": obj.id,
		"descricao": obj.descricao,
		"progresso": _progresso,
		"necessario": obj.quantidade,
		"concluido": _progresso >= obj.quantidade,
		"alvo_id": obj.alvo_id,
		"tipo": obj.tipo,
	}

func tem_objetivo_ativo() -> bool:
	return _ativo and _objetivo_atual() != null

# --- Save / Load ---

func salvar_estado() -> Dictionary:
	return {
		"indice_atual": _indice_atual,
		"progresso": _progresso,
		"recompensas_pagas": _recompensas_pagas.duplicate(),
	}

func carregar_estado(dados: Dictionary) -> void:
	if not dados:
		return
	_indice_atual = int(dados["indice_atual"]) if dados.has("indice_atual") else 0
	_progresso = int(dados["progresso"]) if dados.has("progresso") else 0
	_recompensas_pagas.clear()
	if dados.has("recompensas_pagas"):
		for pago in dados["recompensas_pagas"]:
			_recompensas_pagas.append(str(pago))
	_ativo = _indice_atual < _objetivos.size()
	# Nao paga recompensas de novo ao carregar: so restaura o estado
	if _objetivo_atual():
		_atualizar_hud()
	else:
		# Todos concluidos no save: sem isto o rotulo fica no objetivo
		# inicial emitido no _ready, antes do save carregar.
		emit_signal("todos_objetivos_concluidos")

func zerar() -> void:
	_indice_atual = 0
	_progresso = 0
	_recompensas_pagas.clear()
	_ativo = true
	_verificar_estado_inicial()
