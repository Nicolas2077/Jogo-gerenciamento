extends AnimatedSprite2D

## Visual dos personagens: se o sprite sheet do Espirito existir em
## assets/sprites/personagens/espiritodofogo.png, o Player usa o
## sprite (parado/andando/coletando); Guardioes e o Lutador sao
## desenhados. Sem o arquivo, tudo segue desenhado como antes.

@export var papel_cor: Color = Color(0.35, 0.75, 0.35)
var body_color: Color = Color(0.2, 0.6, 1.0, 1.0)
@export var head_color: Color = Color(0.9, 0.75, 0.6, 1.0)

var _parent_body: CharacterBody2D
var _anim_time: float = 0.0
var _facing_right: bool = true
var _usando_sprite: bool = false

func _ready() -> void:
	_parent_body = get_parent() as CharacterBody2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _parent_body and _parent_body.name == "Player":
		_tentar_sprite()

func _tentar_sprite() -> void:
	var caminho = "res://assets/sprites/personagens/espiritodofogo.png"
	if not ResourceLoader.exists(caminho) and not FileAccess.file_exists(caminho):
		return
	var textura = load(caminho)
	if textura == null:
		var img = Image.load_from_file(caminho)
		if img:
			textura = ImageTexture.create_from_image(img)
	if textura == null:
		return
	var sf = SpriteFrames.new()
	var linhas = {"parado": [0, 4, 5.0], "andando": [48, 6, 8.0], "coletando": [96, 4, 10.0]}
	for nome_anim in linhas.keys():
		sf.add_animation(nome_anim)
		sf.set_animation_speed(nome_anim, float(linhas[nome_anim][2]))
		sf.set_animation_loop(nome_anim, true)
		for i in range(int(linhas[nome_anim][1])):
			var tex = AtlasTexture.new()
			tex.atlas = textura
			tex.region = Rect2(i * 48, int(linhas[nome_anim][0]), 48, 48)
			sf.add_frame(nome_anim, tex)
	sprite_frames = sf
	_usando_sprite = true
	position = Vector2(0, -16)
	play("parado")


var _timer_redesenho: float = 0.0

## Performance: redesenhar so na tela e em ritmo de animacao (12 fps),
## nao todo frame. Fora da tela o visual fica congelado sem custo.
func _redesenhar_se_visivel(delta: float, intervalo: float = 0.083) -> void:
	_timer_redesenho -= delta
	if _timer_redesenho > 0.0:
		return
	_timer_redesenho = intervalo
	var tela = get_viewport_rect().grow(160.0)
	if tela.has_point(get_canvas_transform() * global_position):
		queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(_parent_body):
		return

	# Lock rotation to 0 so character never tilts upside down
	_parent_body.rotation = 0.0

	_anim_time += delta * 6.0  # pulso da chama mesmo parado
	var vel = _parent_body.velocity
	if abs(vel.x) > 5.0:
		_facing_right = vel.x > 0.0

	if vel.length() > 5.0:
		_anim_time += delta * 12.0
	else:
		_anim_time = lerp(_anim_time, 0.0, delta * 10.0)

	if _usando_sprite:
		flip_h = not _facing_right
		var coletando = _parent_body.get("_esta_coletando") == true
		var anim = "parado"
		if coletando:
			anim = "coletando"
		elif vel.length() > 5.0:
			anim = "andando"
		if animation != anim:
			play(anim)
	_redesenhar_se_visivel(delta, 0.033)

func _draw() -> void:
	if _usando_sprite:
		draw_ellipse_custom(Vector2(0, 32), Vector2(14, 7), Color(0, 0, 0, 0.3))
		return
	# Elliptical shadow on ground (never rotates or tilts)
	var shadow_color = Color(0, 0, 0, 0.3)
	draw_ellipse_custom(Vector2(0, 16), Vector2(14, 7), shadow_color)

	# Bobbing offset when walking
	var bob = sin(_anim_time) * 3.0 if _anim_time > 0.0 else 0.0

	# Direction multiplier for horizontal flip
	var dir_mult = 1.0 if _facing_right else -1.0

	# Body (rounded torso rectangle)
	var cor_corpo = body_color
	var eh_robo = _parent_body.get("eh_robo") == true
	var arma_id = ""
	if _parent_body.name == "Player":
		var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
		if equipamentos:
			var armadura = equipamentos.equipado("armadura")
			if armadura:
				cor_corpo = armadura.cor
			arma_id = equipamentos.equipado_id("arma")
	if _parent_body.name == "Player":
		# Espirito da Floresta: chama viva com brilho pulsante.
		var pulso = 1.0 + sin(_anim_time * 2.0) * 0.08
		draw_circle(Vector2(0, -6 + bob), 24.0 * pulso, Color(1.0, 0.75, 0.3, 0.22))
		draw_circle(Vector2(0, -6 + bob), 17.0 * pulso, Color(1.0, 0.62, 0.22, 0.45))
		var chama = PackedVector2Array([
			Vector2(-13, 12 + bob), Vector2(-15, -4 + bob), Vector2(-6, -18 + bob),
			Vector2(0, -34 * pulso + bob), Vector2(7, -18 + bob), Vector2(15, -4 + bob), Vector2(13, 12 + bob)])
		draw_colored_polygon(chama, cor_corpo if cor_corpo != body_color else Color(1.0, 0.58, 0.2, 1))
		var chama_interna = PackedVector2Array([
			Vector2(-7, 10 + bob), Vector2(-8, -2 + bob), Vector2(0, -20 * pulso + bob),
			Vector2(8, -2 + bob), Vector2(7, 10 + bob)])
		draw_colored_polygon(chama_interna, Color(1.0, 0.85, 0.4, 1))
		draw_circle(Vector2(-4 + 3 * dir_mult, -6 + bob), 2.6, Color(0.25, 0.15, 0.05, 1))
		draw_circle(Vector2(5 + 3 * dir_mult, -6 + bob), 2.6, Color(0.25, 0.15, 0.05, 1))
	else:
		# Guardiao de Madeira: tronco, galhos e olhos de Essencia.
		var body_rect = Rect2(-11, -12 + bob, 22, 26)
		draw_rect(Rect2(-13, -14 + bob, 26, 30), Color(0.2, 0.13, 0.07, 1), true)  # contorno escuro do tronco
		draw_rect(body_rect, Color(0.55, 0.42, 0.28, 1), true)
		draw_circle(Vector2(-8, -14 + bob), 2.6, Color(0.95, 0.6, 0.5, 0.75))  # bochechas
		draw_circle(Vector2(8, -14 + bob), 2.6, Color(0.95, 0.6, 0.5, 0.75))
		draw_line(Vector2(-11, -2 + bob), Vector2(11, -2 + bob), Color(0.42, 0.3, 0.18), 2.0)
		draw_line(Vector2(-11, 6 + bob), Vector2(11, 6 + bob), Color(0.42, 0.3, 0.18), 2.0)
		draw_line(Vector2(-11, -6 + bob), Vector2(-20, 4 + bob), Color(0.48, 0.36, 0.22), 5.0)
		draw_line(Vector2(11, -6 + bob), Vector2(20, 4 + bob), Color(0.48, 0.36, 0.22), 5.0)
		if eh_robo:
			var cor_olho = Color(0.4, 0.95, 0.85) if not _parent_body.get("desligado") else Color(0.35, 0.35, 0.38)
			draw_circle(Vector2(-5, -20 + bob), 3.2, cor_olho)
			draw_circle(Vector2(5, -20 + bob), 3.2, cor_olho)
			draw_circle(Vector2(0, 2 + bob), 4.5, cor_olho)  # coracao de Essencia no peito
			draw_line(Vector2(0, -28 + bob), Vector2(0, -36 + bob), Color(0.42, 0.3, 0.18), 3.0)
			draw_circle(Vector2(-4, -38 + bob), 4, Color(0.35, 0.75, 0.3, 1))
			draw_circle(Vector2(4, -40 + bob), 4, Color(0.45, 0.85, 0.35, 1))
	if _parent_body.name != "Player" and _parent_body.get("eh_lutador") == true:
		draw_line(Vector2(18, 2 + bob), Vector2(34, -20 + bob), Color(0.85, 0.87, 0.9, 1), 4.0)
		draw_line(Vector2(14, -2 + bob), Vector2(22, 4 + bob), Color(0.42, 0.3, 0.18, 1), 4.0)
		draw_circle(Vector2(-19, 2 + bob), 10, Color(0.5, 0.36, 0.2, 1))
		draw_arc(Vector2(-19, 2 + bob), 10, 0, TAU, 18, Color(0.35, 0.24, 0.13, 1), 2.5)
		draw_circle(Vector2(-19, 2 + bob), 3.5, Color(0.55, 0.9, 0.75, 1))
		draw_rect(Rect2(-11, -14 + bob, 22, 5), Color(0.8, 0.25, 0.2, 1))
	if _parent_body.name != "Player" and _parent_body.get("papel") != null:
		# Faixa colorida do papel: familia reconhecivel de relance.
		draw_rect(Rect2(-11, -30 + bob, 22, 6), papel_cor)
		draw_circle(Vector2(11, -27 + bob), 3.5, papel_cor.darkened(0.2))
	if _parent_body.name != "Player":
		# Cabeca de tronco do Guardiao (olhos desenhados acima)
		draw_circle(Vector2(0, -20 + bob), 10, Color(0.62, 0.48, 0.32, 1))
		draw_arc(Vector2(0, -20 + bob), 7, 0, TAU, 16, Color(0.48, 0.36, 0.22), 1.5)

func draw_ellipse_custom(pos: Vector2, radius: Vector2, color: Color) -> void:
	var points = 16
	var pts = PackedVector2Array()
	for i in range(points):
		var angle = (float(i) / float(points)) * TAU
		pts.push_back(pos + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_polygon(pts, PackedColorArray([color]))
