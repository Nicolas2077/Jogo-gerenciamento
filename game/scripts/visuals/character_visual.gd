extends AnimatedSprite2D

var _parent_body: CharacterBody2D
var _facing_right: bool = true

func _ready() -> void:
	_parent_body = get_parent() as CharacterBody2D
	var sf = SpriteFrames.new()

	sf.add_animation("parado")
	sf.set_animation_speed("parado", 5.0)
	sf.set_animation_loop("parado", true)
	for i in range(4):
		var tex = AtlasTexture.new()
		var img = Image.load_from_file("res://assets/sprites/personagens/espiritodofogo.png")
		if img:
			tex.atlas = ImageTexture.create_from_image(img)
		else:
			tex.atlas = load("res://assets/sprites/personagens/espiritodofogo.png")
		tex.region = Rect2(i * 48, 0, 48, 48)
		sf.add_frame("parado", tex)

	sf.add_animation("andando")
	sf.set_animation_speed("andando", 8.0)
	sf.set_animation_loop("andando", true)
	for i in range(6):
		var tex = AtlasTexture.new()
		var img = Image.load_from_file("res://assets/sprites/personagens/espiritodofogo.png")
		if img:
			tex.atlas = ImageTexture.create_from_image(img)
		else:
			tex.atlas = load("res://assets/sprites/personagens/espiritodofogo.png")
		tex.region = Rect2(i * 48, 48, 48, 48)
		sf.add_frame("andando", tex)

	sf.add_animation("coletando")
	sf.set_animation_speed("coletando", 10.0)
	sf.set_animation_loop("coletando", true)
	for i in range(4):
		var tex = AtlasTexture.new()
		var img = Image.load_from_file("res://assets/sprites/personagens/espiritodofogo.png")
		if img:
			tex.atlas = ImageTexture.create_from_image(img)
		else:
			tex.atlas = load("res://assets/sprites/personagens/espiritodofogo.png")
		tex.region = Rect2(i * 48, 96, 48, 48)
		sf.add_frame("coletando", tex)

	sprite_frames = sf
	play("parado")
	position = Vector2(0, -16)

func _process(delta: float) -> void:
	if not is_instance_valid(_parent_body):
		return
	_parent_body.rotation = 0.0
	var vel = _parent_body.velocity
	if abs(vel.x) > 5.0:
		_facing_right = vel.x > 0.0
		flip_h = not _facing_right

	var state = _parent_body.get("_state")
	var coletando = false
	if _parent_body.has_method("is_coletando"):
		coletando = _parent_body.is_coletando()
	elif _parent_body.get("_tempo_coleta") != null and float(_parent_body.get("_tempo_coleta")) > 0.0:
		coletando = true
	elif state != null and (state == 2 or str(state).ends_with("COLLECTING")):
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
