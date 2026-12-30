extends Node2D
## Três pinos coloridos, um em cada furo, na ordem certa.

signal puzzle_concluido
signal errou

const CORES: Array[String] = ["vermelho", "amarelo", "verde"]
const FUROS_X: Array[float] = [-270.0, 0.0, 261.0]
const ESPERA_ERRO := 1.2

@export var sequencia_correta: Array[String] = ["vermelho", "amarelo", "verde"]

var sequencia_atual: Array[String] = []
var resolvido := false
## Verdadeiro enquanto a marca de erro está na tela.
var aguardando := false

var _ativo := false
var _tentativa := 0

@onready var _botoes: Array[Area2D] = [
	$BotoesContainer/BotaoVermelho, $BotoesContainer/BotaoAmarelo, $BotoesContainer/BotaoVerde]
@onready var _pinos: Array[Sprite2D] = [
	$PinosContainer/PinoVermelho, $PinosContainer/PinoAmarelo, $PinosContainer/PinoVerde]
@onready var _marcas: Array[Sprite2D] = [$FeedbackSprite, $FeedbackSprite2, $FeedbackSprite3]


func _ready() -> void:
	for i in _botoes.size():
		_botoes[i].input_event.connect(_ao_clicar.bind(CORES[i]))
		_botoes[i].input_pickable = false
	_resetar()


## Teclas 1, 2 e 3 valem como os três botões.
func _unhandled_input(event: InputEvent) -> void:
	if not _ativo or not event is InputEventKey or not event.pressed or event.echo:
		return
	var tecla: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	var indice := [KEY_1, KEY_2, KEY_3].find(tecla)
	if indice < 0:
		indice = [KEY_KP_1, KEY_KP_2, KEY_KP_3].find(tecla)
	if indice >= 0:
		apertar(CORES[indice])
		get_viewport().set_input_as_handled()


func apertar(cor: String) -> void:
	if resolvido or aguardando or not _ativo or sequencia_atual.has(cor):
		return
	var furo := sequencia_atual.size()
	sequencia_atual.append(cor)
	_mostrar(cor, furo)
	Som.tocar("clique")
	if sequencia_atual.size() == CORES.size():
		_verificar()


func set_interacao(ativo: bool) -> void:
	if resolvido:
		return
	_ativo = ativo
	for botao in _botoes:
		botao.input_pickable = ativo
	if not ativo:
		_resetar()


func restaurar_resolvido() -> void:
	_resetar()
	resolvido = true
	_ativo = false
	for botao in _botoes:
		botao.input_pickable = false
	sequencia_atual = sequencia_correta.duplicate()
	for furo in sequencia_atual.size():
		_mostrar(sequencia_atual[furo], furo)
		_marcas[furo].modulate.a = 1.0


func _ao_clicar(_viewport: Node, event: InputEvent, _shape: int, cor: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		apertar(cor)


## O pino da cor vai para o furo da ordem em que foi apertado.
func _mostrar(cor: String, furo: int) -> void:
	var pino := _pinos[CORES.find(cor)]
	pino.position.x = FUROS_X[furo]
	pino.visible = true
	_marcas[furo].frame = 0
	_marcas[furo].modulate.a = 0.45
	_marcas[furo].visible = true


func _verificar() -> void:
	if sequencia_atual == sequencia_correta:
		restaurar_resolvido()
		puzzle_concluido.emit()
		return
	aguardando = true
	for marca in _marcas:
		marca.frame = 1
		marca.modulate.a = 1.0
	Som.tocar("erro")
	errou.emit()
	var tentativa := _tentativa
	var tween := create_tween()
	tween.tween_interval(ESPERA_ERRO)
	tween.tween_callback(func() -> void:
		# Uma espera antiga não pode apagar uma tentativa nova.
		if tentativa == _tentativa:
			_resetar())


func _resetar() -> void:
	_tentativa += 1
	aguardando = false
	sequencia_atual.clear()
	for pino in _pinos:
		pino.visible = false
	for marca in _marcas:
		marca.visible = false
		marca.frame = 0
