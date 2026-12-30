extends Node2D
## Três pinos coloridos, um em cada furo, na ordem certa.

signal puzzle_concluido
signal errou

const CORES: Array[String] = ["vermelho", "amarelo", "verde"]
const FUROS_X: Array[float] = [-270.0, 0.0, 261.0]
const ESPERA_ERRO := 1.2
## Posições em pixels de arte, medidas a partir do centro do painel.
const FUROS_ARTE_X: Array[float] = [-28.0, 0.0, 28.0]
const FURO_ARTE_Y := -23.0
const MARCA_ARTE_Y := -8.0
const BOTAO_ARTE_Y := 14.0
const BOTAO_TAMANHO := Vector2(120, 130)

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
	_montar_arte()
	_resetar()


## O desenho fica na grade de arte, apesar das escalas quebradas da cena.
func _montar_arte() -> void:
	var painel: Sprite2D = $PainelSprite
	painel.material = Arte.sem_luz()
	Arte.ajustar(painel)
	var centro := painel.global_position
	for i in _botoes.size():
		var colisor: CollisionShape2D = _botoes[i].get_node("CollisionShape2D")
		var forma := RectangleShape2D.new()
		forma.size = BOTAO_TAMANHO
		colisor.shape = forma
		colisor.global_transform = Transform2D(0.0, centro + Vector2(FUROS_ARTE_X[i], BOTAO_ARTE_Y) * Arte.U)
		_marcas[i].material = Arte.sem_luz()
		Arte.ajustar(_marcas[i], centro + Vector2(FUROS_ARTE_X[i], MARCA_ARTE_Y) * Arte.U)
		var pino := _pinos[i]
		pino.material = Arte.sem_luz()
		pino.global_scale = Vector2(Arte.U, Arte.U)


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
	_encaixar_pino(pino, furo)
	pino.visible = true
	_marcas[furo].frame = 0
	_marcas[furo].modulate.a = 0.45
	_marcas[furo].visible = true


## position.x continua sendo o valor de FUROS_X; o offset leva o desenho para a grade.
func _encaixar_pino(pino: Sprite2D, furo: int) -> void:
	var painel: Sprite2D = $PainelSprite
	var alvo := painel.global_position + Vector2(FUROS_ARTE_X[furo], FURO_ARTE_Y) * Arte.U
	pino.global_position.y = alvo.y
	pino.position.x = FUROS_X[furo]
	pino.offset.x = (alvo.x - pino.global_position.x) / Arte.U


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
