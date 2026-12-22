extends CharacterBody2D

@export var speed: float = 200.0

var _movement_system: Node

func _ready() -> void:
	_movement_system = get_node("/root/Main/MovementSystem")
	_movement_system.chegou.connect(_on_chegou)
	_movement_system.travado.connect(_on_travado)

func get_speed() -> float:
	return speed

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var destino = get_viewport().get_mouse_position()
		_movement_system.ir_para(self, destino)

func _on_chegou(alvo: Node2D) -> void:
	if alvo == self:
		print("Worker chegou ao destino")

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		print("Worker travado")
