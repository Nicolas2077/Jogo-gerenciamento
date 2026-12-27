extends Resource
class_name ObjetivoDefinition

## Identificador unico do objetivo (ex: "coletar_madeira")
@export var id: String = ""

## Tipo do objetivo: "coletar_recurso", "construir_edificio", "ter_comida"
@export var tipo: String = ""

## ID do alvo: resource_id (ex: "wood"), building_id (ex: "casa") ou item contador (comida_convertida, robo_montado)
@export var alvo_id: String = ""

## Quantidade necessaria para completar
@export var quantidade: int = 1

## Descricao curta exibida no HUD (ex: "Colete madeira 12/20")
@export var descricao: String = ""

## Recompensa paga uma vez ao completar: Dictionary resource_id -> quantidade
@export var recompensa: Dictionary = {}
