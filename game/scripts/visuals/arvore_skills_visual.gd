extends Control

## Arvore de Habilidades visual em tela cheia, na pegada da foto:
## fundo roxo, Espirito no centro embaixo, ramos subindo com nos
## circulares ligados por linhas, aprendido aceso, bloqueado escuro,
## painel direito com nome/icone/descricao/bonus/pontos e botao
## [ESPACO] DESBLOQUEAR (A no controle), [ESC] VOLTAR.
## Ramos: Raiz = PRODUCAO, Chama = GUARDA, Vento = EXPLORACAO.

const IconeScript = preload("res://scripts/visuals/icon_desenhado.gd")

const RAMOS := {
	"raiz": {"titulo": "PRODUÇÃO", "sub": "Raiz", "x": 185.0, "cor": Color(0.45, 0.9, 0.45)},
	"chama": {"titulo": "GUARDA", "sub": "Chama", "x": 450.0, "cor": Color(1.0, 0.6, 0.3)},
	"vento": {"titulo": "EXPLORAÇÃO", "sub": "Vento", "x": 715.0, "cor": Color(0.5, 0.85, 1.0)},
}
# Ordem de baixo pra cima em cada ramo (bifurcacao no meio).
const ORDEM := ["1", "2a", "2b", "3", "4", "5", "6", "7"]
const YS := {"1": 545.0, "2a": 462.0, "2b": 462.0, "3": 380.0, "4": 302.0, "5": 228.0, "6": 156.0, "7": 86.0}
const DX := {"2a": -72.0, "2b": 72.0}
const CENTRO := Vector2(450, 648)
const RAIO_NO := 34.0

# Icone unico por habilidade (item canonico do desenho unico + cor).
const ICONES := {
	"raiz1": "fibra", "raiz2a": "essencia", "raiz2b": "comida", "raiz3": "flor_luminosa",
	"raiz4": "wood", "raiz5": "tabua", "raiz6": "couro_casca", "raiz7": "semente",
	"chama1": "ferro", "chama2a": "obsidiana", "chama2b": "carvao", "chama3": "essencia_concentrada",
	"chama4": "ouro", "chama5": "argila", "chama6": "stone", "chama7": "ambar",
	"vento1": "perola", "vento2a": "gelo_eterno", "vento2b": "comida", "vento3": "vidro",
	"vento4": "erva", "vento5": "agua_pura", "vento6": "cristal", "vento7": "mel",
}
const NOMES_ITEM := {"wood": "Madeira", "stone": "Pedra", "comida": "Comida", "ferro": "Ferro",
	"tabua": "Tábua", "essencia": "Essência", "cristal": "Cristal", "resina": "Resina",
	"gelo_eterno": "Gelo Eterno", "obsidiana": "Obsidiana", "essencia_concentrada": "Ess. Concentrada",
	"mel": "Mel", "fibra": "Fibra", "argila": "Argila", "vidro": "Vidro", "carvao": "Carvão",
	"ouro": "Ouro", "perola": "Pérola", "erva": "Erva", "semente": "Semente",
	"flor_luminosa": "Flor Luminosa", "couro_casca": "Couro de Casca", "ambar": "Âmbar",
	"agua_pura": "Água Pura"}

var selecionada: String = "raiz1"
var _posicoes: Dictionary = {}

func _init() -> void:
	name = "HabilidadesPanel"
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for ramo in RAMOS.keys():
		for sufixo in ORDEM:
			var id_hab = ramo + sufixo
			_posicoes[id_hab] = Vector2(float(RAMOS[ramo]["x"]) + float(DX.get(sufixo, 0.0)), float(YS[sufixo]))

func _hab_sys():
	return get_node_or_null("/root/Main/HabilidadesSystem")

func _xp_sys():
	return get_node_or_null("/root/Main/XpSystem")

func abrir() -> void:
	visible = true
	queue_redraw()

func fechar() -> void:
	visible = false

func posicao_no(id_hab: String) -> Vector2:
	return _posicoes.get(id_hab, CENTRO)

func selecionar(id_hab: String) -> void:
	if _posicoes.has(id_hab):
		selecionada = id_hab
		queue_redraw()

## Navegacao por setas/dpad: no mais proximo na direcao pedida.
func mover_selecao(direcao: Vector2) -> void:
	var atual: Vector2 = posicao_no(selecionada)
	var melhor = ""
	var melhor_pontos = -1e9
	for id_hab in _posicoes.keys():
		if id_hab == selecionada:
			continue
		var delta: Vector2 = Vector2(_posicoes[id_hab]) - atual
		if delta.length() < 10.0:
			continue
		var alinhamento = delta.normalized().dot(direcao)
		if alinhamento < 0.45:
			continue
		var pontos = alinhamento * 120.0 - delta.length()
		if pontos > melhor_pontos:
			melhor_pontos = pontos
			melhor = id_hab
	if melhor != "":
		selecionar(melhor)

## Desbloqueia a selecionada gastando 1 ponto de XP + custo.
func desbloquear_selecionada() -> bool:
	var hab = _hab_sys()
	if not hab:
		return false
	var ok = hab.comprar(selecionada)
	queue_redraw()
	return ok

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for id_hab in _posicoes.keys():
			if Vector2(_posicoes[id_hab]).distance_to(event.position) <= RAIO_NO + 6.0:
				selecionar(id_hab)
				accept_event()
				return
		# Botao DESBLOQUEAR do painel direito.
		if Rect2(920, 526, 300, 56).has_point(event.position):
			desbloquear_selecionada()
			accept_event()
		elif Rect2(1130, 656, 134, 44).has_point(event.position):
			fechar()
			accept_event()

func _estado(id_hab: String) -> String:
	var hab = _hab_sys()
	if not hab:
		return "bloqueada"
	if hab.tem(id_hab):
		return "aprendida"
	var def = hab.definicoes.get(id_hab)
	if def and def.exclui != "" and hab.tem(def.exclui):
		return "fechada"
	if hab.pode_comprar(id_hab):
		return "disponivel"
	return "bloqueada"

func _draw() -> void:
	# Fundo roxo em tela cheia, como na foto.
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.32, 0.12, 0.72))
	draw_rect(Rect2(0, 0, 1280, 360), Color(0.36, 0.15, 0.78, 0.55))
	for i in 40:
		var px = fmod(float(i * 173), 860.0)
		var py = fmod(float(i * 97), 700.0)
		draw_circle(Vector2(px, py), 2.0, Color(1, 1, 1, 0.16))
	var hab = _hab_sys()
	var fonte = get_theme_default_font()
	# Linhas de pre-requisito.
	for ramo in RAMOS.keys():
		var cor_ramo: Color = RAMOS[ramo]["cor"]
		_linha(CENTRO, posicao_no(ramo + "1"), cor_ramo, hab, ramo + "1")
		_linha(posicao_no(ramo + "1"), posicao_no(ramo + "2a"), cor_ramo, hab, ramo + "2a")
		_linha(posicao_no(ramo + "1"), posicao_no(ramo + "2b"), cor_ramo, hab, ramo + "2b")
		_linha(posicao_no(ramo + "2a"), posicao_no(ramo + "3"), cor_ramo, hab, ramo + "3")
		_linha(posicao_no(ramo + "2b"), posicao_no(ramo + "3"), cor_ramo, hab, ramo + "3")
		var anterior = "3"
		for sufixo in ["4", "5", "6", "7"]:
			_linha(posicao_no(ramo + anterior), posicao_no(ramo + sufixo), cor_ramo, hab, ramo + sufixo)
			anterior = sufixo
		# Titulo do ramo embaixo.
		var titulo = str(RAMOS[ramo]["titulo"])
		var largura = fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string(fonte, Vector2(float(RAMOS[ramo]["x"]) - largura / 2.0, 34), titulo,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.85, 0.8, 1.0, 0.85))
	# Espirito no centro embaixo: chama com rosto.
	draw_circle(CENTRO, 40, Color(0.45, 0.25, 0.85))
	draw_circle(CENTRO, 34, Color(1.0, 0.62, 0.25))
	draw_circle(CENTRO + Vector2(0, -16), 13, Color(1.0, 0.85, 0.4))
	draw_circle(CENTRO + Vector2(-9, 2), 4, Color(0.25, 0.15, 0.1))
	draw_circle(CENTRO + Vector2(9, 2), 4, Color(0.25, 0.15, 0.1))
	draw_arc(CENTRO + Vector2(0, 8), 8, 0.3, PI - 0.3, 12, Color(0.25, 0.15, 0.1), 2.5)
	# Nos circulares.
	for id_hab in _posicoes.keys():
		_desenhar_no(id_hab, hab, fonte)
	_desenhar_detalhe(hab, fonte)
	# [ESC] VOLTAR.
	draw_rect(Rect2(1130, 656, 134, 44), Color(0.08, 0.12, 0.3, 0.95))
	draw_string(fonte, Vector2(1144, 685), "[ESC] VOLTAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)

func _linha(de: Vector2, para: Vector2, cor_ramo: Color, hab, id_destino: String) -> void:
	var acesa = hab != null and hab.tem(id_destino)
	var cor = Color(0.75, 1.0, 0.35) if acesa else Color(cor_ramo.r, cor_ramo.g, cor_ramo.b, 0.45)
	draw_line(de, para, cor, 4.0 if acesa else 3.0)

func _desenhar_no(id_hab: String, hab, fonte) -> void:
	var pos: Vector2 = _posicoes[id_hab]
	var ramo = id_hab.substr(0, id_hab.length() - (2 if id_hab.ends_with("a") or id_hab.ends_with("b") else 1))
	var cor_ramo: Color = RAMOS.get(ramo, RAMOS["raiz"])["cor"]
	var estado = _estado(id_hab)
	var fundo = Color(0.55, 0.35, 0.95)
	match estado:
		"aprendida":
			fundo = cor_ramo
		"disponivel":
			fundo = Color(0.62, 0.42, 1.0)
		"fechada":
			fundo = Color(0.3, 0.22, 0.45)
		_:
			fundo = Color(0.42, 0.28, 0.72)
	if estado == "aprendida":
		draw_circle(pos, RAIO_NO + 7, Color(0.75, 1.0, 0.35, 0.55))
	draw_circle(pos, RAIO_NO, fundo)
	draw_arc(pos, RAIO_NO, 0, TAU, 40, Color(0.2, 0.1, 0.45), 3.0)
	var item = str(ICONES.get(id_hab, "essencia"))
	var modulate_icon = Color(1, 1, 1, 1) if estado in ["aprendida", "disponivel"] else Color(0.55, 0.55, 0.65, 0.8)
	# Icone unico desenhado com o mesmo desenho dos itens do jogo.
	var ci = self
	IconeScript.desenhar_item(ci, item, pos, 1.15)
	if estado == "bloqueada" or estado == "fechada":
		draw_circle(pos, RAIO_NO, Color(0.15, 0.08, 0.35, 0.45))
	if estado == "aprendida":
		draw_string(fonte, pos + Vector2(RAIO_NO - 8, -RAIO_NO + 14), "✓",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.8, 1.0, 0.4))
	if id_hab == selecionada:
		draw_arc(pos, RAIO_NO + 6, 0, TAU, 44, Color.WHITE, 4.0)

func _desenhar_detalhe(hab, fonte) -> void:
	var painel = Rect2(884, 36, 372, 596)
	draw_rect(painel, Color(0.07, 0.16, 0.38, 0.98))
	draw_rect(Rect2(884, 36, 372, 64), Color(0.05, 0.1, 0.28, 0.98))
	if not hab or not hab.definicoes.has(selecionada):
		return
	var def = hab.definicoes[selecionada]
	var nome = str(def.nome).to_upper()
	var largura = fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	draw_string(fonte, Vector2(884 + (372 - largura) / 2.0, 78), nome,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(0.85, 1.0, 0.35))
	# Icone grande em circulo roxo.
	var centro_icone = Vector2(1070, 196)
	draw_circle(centro_icone, 58, Color(0.55, 0.35, 0.95))
	IconeScript.desenhar_item(self, str(ICONES.get(selecionada, "essencia")), centro_icone, 2.1)
	# Descricao + bonus numerico real.
	_texto_quebrado(fonte, str(def.descricao), Vector2(924, 292), 292, 20, Color(0.75, 0.95, 1.0))
	_texto_quebrado(fonte, hab.bonus_texto(selecionada), Vector2(924, 356), 292, 20, Color(0.6, 1.0, 0.75))
	draw_line(Vector2(924, 430), Vector2(1216, 430), Color(1, 1, 1, 0.35), 2.0)
	# Custo em itens + pontos.
	var xp = _xp_sys()
	var pontos = int(xp.pontos) if xp else 0
	var custo_partes: Array[String] = []
	var inv = get_node_or_null("/root/Main/InventarioSystem")
	for res_id in def.custo.keys():
		var tem_qtd = inv.consultar(res_id) if inv else 0
		custo_partes.append("%s %d/%d" % [str(NOMES_ITEM.get(res_id, res_id)), tem_qtd, int(def.custo[res_id])])
	if not custo_partes.is_empty():
		_texto_quebrado(fonte, "Custo: " + " · ".join(custo_partes), Vector2(924, 458), 292, 17, Color(1.0, 0.9, 0.6))
	var estado = _estado(selecionada)
	var texto_pontos = "PONTOS DE HABILIDADE NECESSÁRIOS (1/%d)" % pontos
	if estado == "aprendida":
		texto_pontos = "HABILIDADE APRENDIDA ✓"
	elif estado == "fechada":
		texto_pontos = "FECHADA: você escolheu o outro lado"
	draw_string(fonte, Vector2(906, 512), texto_pontos, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.75, 1.0, 0.35))
	# Botao [ESPACO] DESBLOQUEAR (A no controle).
	var pode = hab.pode_comprar(selecionada)
	var cor_botao = Color(0.78, 0.95, 0.25) if pode else Color(0.35, 0.4, 0.35)
	draw_rect(Rect2(920, 526, 300, 56), cor_botao)
	var rotulo = "[ESPAÇO] DESBLOQUEAR" if estado != "aprendida" else "APRENDIDA"
	var largura_b = fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	draw_string(fonte, Vector2(920 + (300 - largura_b) / 2.0, 562), rotulo,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.12, 0.2, 0.08) if pode else Color(0.85, 0.85, 0.85))
	draw_string(fonte, Vector2(924, 606), "Setas/D-pad: navegar · A do controle desbloqueia",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.85, 1.0, 0.8))

func _texto_quebrado(fonte, texto: String, pos: Vector2, largura_max: float, tamanho: int, cor: Color) -> void:
	var palavras = texto.split(" ")
	var linha = ""
	var y = pos.y
	for palavra in palavras:
		var tentativa = palavra if linha == "" else linha + " " + palavra
		if fonte.get_string_size(tentativa, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura_max and linha != "":
			draw_string(fonte, Vector2(pos.x, y), linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)
			y += tamanho + 6
			linha = palavra
		else:
			linha = tentativa
	if linha != "":
		draw_string(fonte, Vector2(pos.x, y), linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)
