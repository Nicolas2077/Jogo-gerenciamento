extends "res://scripts/core/building.gd"
class_name Fazenda

## Tempo (segundos) para passar de um estagio para o próximo. Vem dos dados.
@export var tempo_crescimento: float = 12.0

## Quantidade de comida produzida por colheita.
@export var comida_por_colheita: int = 1

## Estagio atual: 0=terra, 1=broto, 2=crescida, 3=pronta
var _estagio: int = 0
var _timer_crescimento: float = 0.0

const ESTAGIO_PRONTO := 3
const NOMES_ESTAGIOS := ["terra", "broto", "crescida", "pronta"]

func _ready() -> void:
    _estagio = 0
    _timer_crescimento = 0.0
    _atualizar_visual()

func _process(delta: float) -> void:
    if _estagio < ESTAGIO_PRONTO:
        var ritmo = 1.0
        var main = get_tree().get_root().find_child("Main", true, false)
        if main:
            var clima = main.get_node_or_null("ClimaSystem")
            if clima:
                ritmo *= clima.mult_horta()  # estacao: primavera farta, inverno lento
                if clima.chovendo:
                    ritmo *= 1.5  # chuva acelera a plantacao
            for w in main.get_tree().get_nodes_in_group("workers"):
                if str(w.get("papel")) == "cuidador" and global_position.distance_to(w.global_position) < 260.0:
                    ritmo *= 1.6
                    break
            var tec = main.get_node_or_null("TecnologiaSystem")
            if tec and tec.pesquisada("agricultura"):
                ritmo *= 1.4
        _timer_crescimento += delta * ritmo
        if _timer_crescimento >= tempo_crescimento:
            _timer_crescimento = 0.0
            _estagio += 1
            _atualizar_visual()

## Colhe a fazenda se estiver pronta. Retorna quantidade de comida produzida.
## Adubo da Floresta (criaturas produzem): acelera o crescimento.
func aplicar_adubo() -> bool:
    if _estagio >= ESTAGIO_PRONTO:
        return false
    _timer_crescimento += tempo_crescimento * 0.75
    var main_adubo = get_tree().get_root().find_child("Main", true, false)
    if main_adubo:
        var inv_adubo = main_adubo.get_node_or_null("InventarioSystem")
        if inv_adubo:
            inv_adubo.adicionar("adubo_aplicado", 1)
    return true

func colher() -> int:
    if _estagio == ESTAGIO_PRONTO:
        _estagio = 0
        _timer_crescimento = 0.0
        _atualizar_visual()
        var qtd = comida_por_colheita
        # Moinho perto dobra a colheita (raio vem dos dados do Moinho).
        var main = get_tree().get_root().find_child("Main", true, false)
        if main:
            var raio = load("res://scripts/data/moinho.tres").raio_efeito
            for c in main.get_children():
                if (c.get("building_id") != null) and c.building_id == "moinho" and not c.is_queued_for_deletion():
                    if global_position.distance_to(c.global_position) <= raio:
                        qtd *= 2
                        break
            var hab = main.get_node_or_null("HabilidadesSystem")
            if hab and hab.tem("raiz2b"):
                qtd *= 2
            var inv_colheita = main.get_node_or_null("InventarioSystem")
            if inv_colheita:
                inv_colheita.adicionar("comida_colhida", qtd)
        return qtd
    return 0

## Progresso da comida crescendo, para a barrinha sobre a Horta.
func progresso_item() -> Dictionary:
    if _estagio >= ESTAGIO_PRONTO:
        return {}
    var fracao = (float(_estagio) + clampf(_timer_crescimento / maxf(tempo_crescimento, 0.1), 0.0, 1.0)) / float(ESTAGIO_PRONTO)
    return {"item": "comida", "fracao": clampf(fracao, 0.0, 1.0)}

## Retorna true se a fazenda esta pronta para colheita.
func esta_pronta() -> bool:
    return _estagio == ESTAGIO_PRONTO

## Retorna o nome do estagio atual.
func nome_estagio() -> String:
    return NOMES_ESTAGIOS[_estagio]

func _atualizar_visual() -> void:
    var vis = get_node_or_null("BuildingVisual")
    if vis:
        vis.set("estagio_fazenda", _estagio)
        vis.queue_redraw()
