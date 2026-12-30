extends Camera2D
## Segue o jogador sem mostrar nada fora do mapa; foca puzzles e mostra o mapa inteiro.

const ZOOM_JOGO := 0.6
const TEMPO_MAPA := 0.25
const DURACAO_TREMOR := 0.2

@export var alvo: Node2D
@export var mapa: Sprite2D

var visao_geral := false
## Impede abrir a visão geral (modo puzzle, saída da fase).
var bloqueada := false

var _focando := false
var _ponto_foco := Vector2.ZERO
var _zoom_foco := ZOOM_JOGO
var _centro := Vector2.ZERO
var _tween: Tween
var _tremor := 0.0
var _forca := 0.0


func _ready() -> void:
	top_level = true
	scale = Vector2.ONE
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	zoom = Vector2.ONE * ZOOM_JOGO
	make_current()
	reposicionar.call_deferred()


func reposicionar() -> void:
	if _tween != null and not visao_geral:
		_tween.kill()
		zoom = Vector2.ONE * ZOOM_JOGO
	_centro = limitar(_ponto_desejado(), zoom.x)
	global_position = _na_tela(_centro, zoom.x)


func focar(ponto: Vector2, zoom_alvo: float) -> void:
	_focando = true
	_ponto_foco = ponto
	_zoom_foco = zoom_alvo


func soltar_foco() -> void:
	_focando = false


func tremer(forca: float) -> void:
	_forca = forca
	_tremor = DURACAO_TREMOR


func retangulo_mapa() -> Rect2:
	var meio := mapa.texture.get_size() / 2.0
	var inicio := mapa.to_global(-meio)
	return Rect2(inicio, mapa.to_global(meio) - inicio)


## Ajusta o centro para a visão não passar da borda do mapa.
func limitar(centro: Vector2, zoom_atual: float) -> Vector2:
	var area := retangulo_mapa()
	var visao := get_viewport_rect().size / zoom_atual
	for eixo in 2:
		if visao[eixo] >= area.size[eixo]:
			centro[eixo] = area.get_center()[eixo]
		else:
			centro[eixo] = clampf(centro[eixo],
					area.position[eixo] + visao[eixo] / 2.0, area.end[eixo] - visao[eixo] / 2.0)
	return centro


func alternar_mapa() -> void:
	visao_geral = not visao_geral
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if visao_geral:
		var area := retangulo_mapa()
		var visao := get_viewport_rect().size
		var z := minf(visao.x / area.size.x, visao.y / area.size.y)
		_tween.tween_property(self, "zoom", Vector2(z, z), TEMPO_MAPA)
		_tween.tween_property(self, "global_position", area.get_center(), TEMPO_MAPA)
		alvo.travado = true
	else:
		_centro = limitar(alvo.global_position, ZOOM_JOGO)
		_tween.tween_property(self, "zoom", Vector2.ONE * ZOOM_JOGO, TEMPO_MAPA)
		_tween.tween_property(self, "global_position", _centro, TEMPO_MAPA)
		alvo.travado = false


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("mapa") and not bloqueada:
		alternar_mapa()
	_tremer_quadro(delta)
	if visao_geral or (_tween != null and _tween.is_running()):
		return
	var peso := 1.0 - exp(-8.0 * delta)
	var z := lerpf(zoom.x, _zoom_foco if _focando else ZOOM_JOGO, peso)
	zoom = Vector2(z, z)
	_centro = _centro.lerp(limitar(_ponto_desejado(), z), peso)
	global_position = _na_tela(limitar(_centro, z), z)


## Centro em pixel inteiro de tela, para a arte não tremer.
func _na_tela(ponto: Vector2, z: float) -> Vector2:
	return (ponto * z).round() / z


func _ponto_desejado() -> Vector2:
	if _focando:
		return _ponto_foco
	return alvo.global_position


func _tremer_quadro(delta: float) -> void:
	if _tremor <= 0.0:
		return
	_tremor -= delta
	if _tremor > 0.0:
		offset = _na_tela(Vector2(randf_range(-_forca, _forca), randf_range(-_forca, _forca)), zoom.x)
	else:
		offset = Vector2.ZERO
