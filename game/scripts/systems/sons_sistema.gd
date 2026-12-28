extends Node
class_name SonsSystem

## Sons gerados no proprio jogo (nenhum arquivo de audio): ondas
## sintetizadas na abertura — coleta, drop caindo, pegar item,
## construir, producao pronta, chefe e ambiente da floresta em
## loop (vento + passarinhos). Volume baixo, com trava anti-spam
## por tipo. O botao Som do menu continua mandando (bus mute).

const TAXA := 22050
const INTERVALO_MINIMO := 0.09

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _ultimo_toque: Dictionary = {}
var _ambiente: AudioStreamPlayer
var toques: Dictionary = {}  # contagem por tipo (prova/teste)

func _ready() -> void:
	_gerar_todos()
	for i in 8:
		var player = AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_ambiente = AudioStreamPlayer.new()
	_ambiente.stream = _streams["ambiente"]
	_ambiente.volume_db = -26.0
	add_child(_ambiente)
	_ambiente.play()
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	if construcao and construcao.has_signal("construcao_criada"):
		construcao.construcao_criada.connect(func(_id, _pos): tocar("construir"))

func tocar(tipo: String) -> bool:
	if not _streams.has(tipo):
		return false
	var agora = Time.get_ticks_msec() / 1000.0
	if agora - float(_ultimo_toque.get(tipo, -10.0)) < INTERVALO_MINIMO:
		return false
	_ultimo_toque[tipo] = agora
	toques[tipo] = int(toques.get(tipo, 0)) + 1
	for player in _players:
		if not player.playing:
			player.stream = _streams[tipo]
			player.volume_db = -12.0
			player.pitch_scale = randf_range(0.94, 1.06)
			player.play()
			return true
	return true

func _gerar_todos() -> void:
	_streams["coleta"] = _tom([520.0, 780.0], 0.14, 0.5)
	_streams["drop"] = _tom([340.0, 220.0], 0.12, 0.35)
	_streams["pegar"] = _tom([660.0, 990.0], 0.12, 0.45)
	_streams["construir"] = _tom([180.0, 240.0, 360.0], 0.3, 0.55)
	_streams["producao"] = _tom([880.0, 1174.0], 0.16, 0.35)
	_streams["chefe"] = _tom([110.0, 98.0, 73.0], 0.7, 0.6)
	_streams["ambiente"] = _ambiente_loop()

## Sequencia de notas senoidais com envelope suave.
func _tom(notas: Array, duracao: float, volume: float) -> AudioStreamWAV:
	var total = int(TAXA * duracao)
	var dados = PackedByteArray()
	dados.resize(total * 2)
	var por_nota = maxi(total / maxi(notas.size(), 1), 1)
	for i in total:
		var nota = float(notas[mini(i / por_nota, notas.size() - 1)])
		var t = float(i) / TAXA
		var envelope = sin(PI * float(i) / float(total))
		var amostra = sin(TAU * nota * t) * envelope * volume
		amostra += sin(TAU * nota * 2.0 * t) * envelope * volume * 0.25
		var valor = int(clampf(amostra, -1.0, 1.0) * 32767.0)
		dados.encode_s16(i * 2, valor)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = TAXA
	stream.data = dados
	return stream

## Loop de ambiente: vento (ruido filtrado por soma de senos
## graves) + passarinhos de tempos em tempos, 6s em loop.
func _ambiente_loop() -> AudioStreamWAV:
	var duracao = 6.0
	var total = int(TAXA * duracao)
	var dados = PackedByteArray()
	dados.resize(total * 2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 20261227
	var ruido = 0.0
	for i in total:
		var t = float(i) / TAXA
		ruido = ruido * 0.98 + rng.randf_range(-1.0, 1.0) * 0.02
		var vento = ruido * (0.6 + 0.4 * sin(TAU * t / duracao))
		var passaro = 0.0
		for inicio in [0.8, 2.6, 4.4]:
			var dt = t - inicio
			if dt >= 0.0 and dt < 0.35:
				passaro += sin(TAU * (2400.0 + 600.0 * sin(TAU * dt * 6.0)) * dt) * sin(PI * dt / 0.35) * 0.08
		var amostra = clampf(vento + passaro, -1.0, 1.0)
		dados.encode_s16(i * 2, int(amostra * 32767.0))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = TAXA
	stream.data = dados
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = total
	return stream
