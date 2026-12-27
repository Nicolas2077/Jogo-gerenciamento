extends Node
class_name ObjetivoSystem

signal objetivo_atualizado(descricao: String, progresso: int, necessario: int)
signal objetivo_concluido(id: String, recompensa: Dictionary)
signal todos_objetivos_concluidos()

var _inventario: InventarioSystem
var _construcao_sys: ConstrucaoSystem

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
		_construcao_sys.trabalhador_contratado.connect(_on_trabalhador_contratado)

	_carregar_objetivos()
	_ativo = true
	_verificar_estado_inicial()

func _carregar_objetivos() -> void:
	var ids = [
		"res://scripts/data/objetivo_coletar_madeira.tres",
		"res://scripts/data/objetivo_construir_casa.tres",
		"res://scripts/data/objetivo_contratar_trabalhador.tres",
		"res://scripts/data/objetivo_construir_fazenda.tres",
		"res://scripts/data/objetivo_juntar_comida.tres",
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
		"contratar_trabalhador":
			_progresso = _construcao_sys.trabalhadores_atual if _construcao_sys else 0
		"ter_comida":
			_progresso = _inventario.consultar(obj.alvo_id) if _inventario else 0
		"coletar_recurso":
			_progresso = _inventario.consultar(obj.alvo_id) if _inventario else 0
	_atualizar_hud()
	_verificar_conclusao()

func _contar_edificios(building_id: String) -> int:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return 0
	var count = 0
	for c in main.get_children():
		if c is BuildingNode and c.building_id == building_id and not c.is_queued_for_deletion():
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

func _on_trabalhador_contratado() -> void:
	if not _ativo:
		return
	var obj = _objetivo_atual()
	if not obj:
		return
	if obj.tipo == "contratar_trabalhador":
		_progresso = _construcao_sys.trabalhadores_atual if _construcao_sys else 0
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
			_inventario.adicionar(res_id, qtd)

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
	_recompensas_pagas = Array(dados["recompensas_pagas"]) if dados.has("recompensas_pagas") else []
	_ativo = _indice_atual < _objetivos.size()
	# Nao paga recompensas de novo ao carregar: so restaura o estado
	_atualizar_hud()

func zerar() -> void:
	_indice_atual = 0
	_progresso = 0
	_recompensas_pagas.clear()
	_ativo = true
	_verificar_estado_inicial()
