extends CanvasLayer
## Informações na tela durante a fase. Nada aqui bloqueia cliques.

const COR_PENDENTE := Color(0.62, 0.62, 0.62, 0.85)
const COR_FUNDO_PENDENTE := Color(0.937, 0.988, 0.741, 0.22)
const COR_FUNDO_RESOLVIDO := Color(0.937, 0.988, 0.741, 0.85)
const COR_ALERTA := Color(1.0, 0.35, 0.3)
const TAMANHO_ICONE := Vector2(36, 36)
const MARGEM_ICONE := 3.0

var _restante := 0.0

@onready var _titulo: Label = %Titulo
@onready var _icones: HBoxContainer = %Icones
@onready var _tempo: Label = %Tempo
@onready var _painel_mensagem: PanelContainer = %PainelMensagem
@onready var _mensagem: Label = %Mensagem
@onready var _painel_dica: PanelContainer = %PainelDica
@onready var _dica: Label = %Dica
@onready var _rodape: Label = %Rodape


func _ready() -> void:
	_painel_mensagem.hide()
	_painel_dica.hide()


func _process(delta: float) -> void:
	if _restante > 0.0:
		_restante -= delta
		if _restante <= 0.0:
			_painel_mensagem.hide()


func configurar(titulo: String, icones: Array) -> void:
	_titulo.text = titulo
	for filho in _icones.get_children():
		_icones.remove_child(filho)
		filho.queue_free()
	for textura: Texture2D in icones:
		var icone := TextureRect.new()
		icone.texture = textura
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icone.self_modulate = COR_PENDENTE
		icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(MARGEM_ICONE))
		var fundo := ColorRect.new()
		fundo.color = COR_FUNDO_PENDENTE
		fundo.custom_minimum_size = TAMANHO_ICONE + Vector2.ONE * MARGEM_ICONE * 2.0
		fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fundo.add_child(icone)
		_icones.add_child(fundo)


func marcar_resolvido(i: int) -> void:
	if i >= 0 and i < _icones.get_child_count():
		var fundo := _icones.get_child(i) as ColorRect
		fundo.color = COR_FUNDO_RESOLVIDO
		(fundo.get_child(0) as CanvasItem).self_modulate = Color.WHITE


func mostrar_tempo(texto: String, alerta: bool) -> void:
	_tempo.text = texto
	_tempo.modulate = COR_ALERTA if alerta else Color.WHITE


func mostrar_dica_interacao(texto: String) -> void:
	_dica.text = texto
	_painel_dica.visible = not texto.is_empty()


func mensagem(texto: String, segundos := 3.0) -> void:
	_mensagem.text = texto
	_restante = segundos
	_painel_mensagem.show()


func mostrar_rodape(visivel: bool) -> void:
	_rodape.visible = visivel


func texto_mensagem() -> String:
	return _mensagem.text if _painel_mensagem.visible else ""
