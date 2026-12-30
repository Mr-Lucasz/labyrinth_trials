extends CanvasLayer
## Escurece, troca de cena e clareia. Toda troca de cena passa por aqui.

var duracao := 0.3
var ocupado := false
var _cortina: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cortina = ColorRect.new()
	_cortina.color = Color.BLACK
	_cortina.modulate.a = 0.0
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cortina)
	_cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func trocar(caminho: String) -> void:
	if ocupado:
		return
	ocupado = true
	_cortina.mouse_filter = Control.MOUSE_FILTER_STOP
	await _esmaecer(1.0)
	# Espera um quadro: não se pode remover a cena dentro de um sinal de física.
	await get_tree().process_frame
	get_tree().paused = false
	if get_tree().change_scene_to_file(caminho) != OK:
		push_error("Não foi possível abrir %s" % caminho)
	await get_tree().process_frame
	await get_tree().process_frame
	await _esmaecer(0.0)
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ocupado = false


func _esmaecer(alfa: float) -> void:
	if duracao <= 0.0:
		_cortina.modulate.a = alfa
		return
	var tween := create_tween()
	tween.tween_property(_cortina, "modulate:a", alfa, duracao)
	await tween.finished
