extends Node
## Música contínua e efeitos sonoros. Os efeitos são gerados por código.

const TAXA := 22050
const ATAQUE := 0.005
const NUM_PLAYERS := 6
const MUSICA := preload("res://sons/GarnaVutka - Moment of Inspiration (Full version).wav")
const SUCESSO := preload("res://sons/som_sucesso.mp3")

## Último efeito pedido (usado pelos testes).
var ultimo := ""
var _sons: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _proximo := 0
var _musica: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_barramento("Musica")
	_criar_barramento("Efeitos")
	_gerar_sons()
	for i in NUM_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = &"Efeitos"
		add_child(player)
		_players.append(player)
	_musica = AudioStreamPlayer.new()
	_musica.stream = MUSICA
	_musica.bus = &"Musica"
	_musica.volume_db = -14.0
	_musica.finished.connect(_musica.play)
	add_child(_musica)
	_musica.play()


func tocar(nome: String) -> void:
	if not _sons.has(nome):
		push_warning("Som desconhecido: %s" % nome)
		return
	ultimo = nome
	var player := _players[_proximo]
	_proximo = (_proximo + 1) % NUM_PLAYERS
	player.stream = _sons[nome]
	player.play()


func _criar_barramento(nome: String) -> void:
	if AudioServer.get_bus_index(nome) >= 0:
		return
	AudioServer.add_bus()
	var indice := AudioServer.bus_count - 1
	AudioServer.set_bus_name(indice, nome)
	AudioServer.set_bus_send(indice, &"Master")


func _gerar_sons() -> void:
	_sons["sucesso"] = SUCESSO
	_sons["passo"] = _wav(_ruido(0.05), 0.12)
	_sons["pegar"] = _wav(_tom(440.0, 660.0, 0.09, true), 0.18)
	_sons["soltar"] = _wav(_tom(330.0, 220.0, 0.09, true), 0.18)
	_sons["encaixe"] = _wav(_somar(_tom(523.0, 523.0, 0.16, false), _tom(784.0, 784.0, 0.16, false)), 0.3)
	_sons["girar"] = _wav(_tom(300.0, 300.0, 0.06, true), 0.16)
	_sons["clique"] = _wav(_tom(700.0, 700.0, 0.04, false), 0.3)
	_sons["erro"] = _wav(_tom(196.0, 147.0, 0.28, true), 0.22)
	_sons["alerta"] = _wav(_tom(880.0, 880.0, 0.08, false), 0.35)
	_sons["portal"] = _wav(_sequencia([262.0, 330.0, 392.0, 523.0], 0.6), 0.35)
	_sons["derrota"] = _wav(_sequencia([392.0, 330.0, 262.0, 196.0], 0.8), 0.35)


## Tom que desliza de uma frequência para a outra, com amostras entre -1 e 1.
func _tom(inicio: float, fim: float, duracao: float, quadrada: bool) -> PackedFloat32Array:
	var total := int(duracao * TAXA)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var fase := 0.0
	for i in total:
		var frequencia := lerpf(inicio, fim, float(i) / float(total))
		fase = fmod(fase + frequencia / TAXA, 1.0)
		var valor := sin(fase * TAU)
		if quadrada:
			valor = 1.0 if fase < 0.5 else -1.0
		amostras[i] = valor * _envelope(i, total)
	return amostras


func _sequencia(frequencias: Array, duracao: float) -> PackedFloat32Array:
	var amostras := PackedFloat32Array()
	for frequencia: float in frequencias:
		amostras.append_array(_tom(frequencia, frequencia, duracao / frequencias.size(), false))
	return amostras


func _ruido(duracao: float) -> PackedFloat32Array:
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 7
	var total := int(duracao * TAXA)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var filtrado := 0.0
	for i in total:
		filtrado = lerpf(filtrado, sorteio.randf_range(-1.0, 1.0), 0.18)
		amostras[i] = clampf(filtrado * 3.0, -1.0, 1.0) * _envelope(i, total)
	return amostras


## Ataque curto e queda linear até zero, para não estalar.
func _envelope(i: int, total: int) -> float:
	var ataque := int(ATAQUE * TAXA)
	if i < ataque:
		return float(i) / float(ataque)
	return 1.0 - float(i - ataque) / float(maxi(total - ataque, 1))


func _somar(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var resultado := a.duplicate()
	for i in mini(a.size(), b.size()):
		resultado[i] = (a[i] + b[i]) * 0.5
	return resultado


func _wav(amostras: PackedFloat32Array, volume: float) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(amostras.size() * 2)
	for i in amostras.size():
		bytes.encode_s16(i * 2, int(clampf(amostras[i] * volume, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = TAXA
	wav.data = bytes
	return wav
