#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

func _initialize():
	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena main.tscn")
		quit(1)
	
	var main = scene.instantiate()
	if not main: 
		push_error("Falha ao instanciar cena principal")
		quit(1)
	
	var player = main.get_node("Player")
	if not player:
		push_error("Player não encontrado na cena")
		quit(1)
	
	if not player.has_method("_physics_process"):
		push_error("Player não tem _physics_process")
		quit(1)
	
	print("TESTE PASSOU: Cena carrega, Player existe, script anexado")
	quit(0)
