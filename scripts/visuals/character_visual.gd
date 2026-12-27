extends AnimatedSprite2D

var _parent_body: CharacterBody2D
var _facing_right: bool = true

func _ready() -> void:
	_parent_body = get_parent() as CharacterBody2D
	# Configurar SpriteFrames via codigo para garantir fatiamento 48x48 exato e animações robustas
	var sf = SpriteFrames.new()

	# Animações padrão exigidas: parado, andando, coletando
	# Vamos mapear as linhas da sheet 288x192 (6 colunas x 4 linhas de 48x48)
	# Linha 0 (y=0): parado (ex: frames 0, 1, 2, 3)
	# Linha 1 (y=48): andando (ex: frames 0 a 5)
	# Linha 2 (y=96): coletando / ação (ex: frames 0 a 3)

	sf.add_animation("parado")
	sf.set_animation_speed("parado", 5.0)
	sf.set_animation_loop("parado", true)
	for i in range(4):
		var tex = AtlasTexture.new()
		tex.atlas = preload("res://assets/sprites/personagens/espiritodofogo.png")
		tex.region = Rect2(i * 48, 0, 48, 48)
		sf.add_frame("parado", tex)

	sf.add_animation("andando")
	sf.set_animation_speed("andando", 8.0)
	sf.set_animation_loop("andando", true)
	for i in range(6):
		var tex = AtlasTexture.new()
		tex.atlas = preload("res://assets/sprites/personagens/espiritodofogo.png")
		tex.region = Rect2(i * 48, 48, 48, 48)
		sf.add_frame("andando", tex)

	sf.add_animation("coletando")
	sf.set_animation_speed("coletando", 10.0)
	sf.set_animation_loop("coletando", true)
	for i in range(4):
		var tex = AtlasTexture.new()
		tex.atlas = preload("res://assets/sprites/personagens/espiritodofogo.png")
		tex.region = Rect2(i * 48, 96, 48, 48)
		sf.add_frame("coletando", tex)

	sprite_frames = sf
	play("parado")

	# Ajuste de posição / pés no chão sem flutuar nem afundar (offset vertical de -16 para alinhar o centro com os pés)
	position = Vector2(0, -16)

func _process(delta: float) -> void:
	if not is_instance_valid(_parent_body):
		return

	# Travar rotação do parent para nunca virar de cabeça para baixo
	_parent_body.rotation = 0.0

	var vel = _parent_body.velocity
	if abs(vel.x) > 5.0:
		_facing_right = vel.x > 0.0
		# Em Godot, flip_h = true inverte horizontalmente sem afetar vertical (não vira de cabeça para baixo)
		flip_h = not _facing_right

	# Verificar se está coletando ou andando ou parado
	var state = _parent_body.get("_state")
	# Se o parent tiver estado de coleta ou _tempo_coleta > 0
	var coletando = false
	if _parent_body.has_method("is_coletando"):
		coletando = _parent_body.is_coletando()
	elif _parent_body.get("_tempo_coleta") != null and float(_parent_body.get("_tempo_coleta")) > 0.0:
		coletando = true
	elif state != null and (state == 2 or str(state).ends_with("COLLECTING")): # State.COLLECTING = 2
		coletando = true

	if coletando:
		if animation != "coletando":
			play("coletando")
	elif vel.length() > 5.0:
		if animation != "andando":
			play("andando")
	else:
		if animation != "parado":
			play("parado")
