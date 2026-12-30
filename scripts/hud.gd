extends CanvasLayer
## Informações na tela durante a fase. Nada aqui bloqueia cliques.

const COR_ALERTA := Color(1.0, 0.45, 0.35)
const COR_TEMPO := Color(0.937, 0.988, 0.741)
## Acima disto o texto quebra em linhas.
const LARGURA_MAXIMA := 760.0

var _fase := 1
var _restante := 0.0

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


## O título aparece na mensagem de entrada; o painel do canto fica só com os ícones.
func configurar(_titulo: String, fase: int) -> void:
	_fase = fase
	for filho in _icones.get_children():
		_icones.remove_child(filho)
		filho.queue_free()
	for i in 3:
		var icone := TextureRect.new()
		icone.texture = Arte.tex("interface/icone_%d_%d.png" % [fase, i])
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icones.add_child(icone)


func marcar_resolvido(i: int) -> void:
	if i >= 0 and i < _icones.get_child_count():
		(_icones.get_child(i) as TextureRect).texture = Arte.tex("interface/icone_%d_%d_ok.png" % [_fase, i])


func mostrar_tempo(texto: String, alerta: bool) -> void:
	_tempo.text = texto
	_tempo.add_theme_color_override("font_color", COR_ALERTA if alerta else COR_TEMPO)


func mostrar_dica_interacao(texto: String) -> void:
	_dica.text = texto
	_ajustar(_painel_dica, _dica)
	_painel_dica.visible = not texto.is_empty()


func mensagem(texto: String, segundos := 3.0) -> void:
	_mensagem.text = texto
	_ajustar(_painel_mensagem, _mensagem)
	_restante = segundos
	_painel_mensagem.show()


func mostrar_rodape(visivel: bool) -> void:
	_rodape.visible = visivel


func texto_mensagem() -> String:
	return _mensagem.text if _painel_mensagem.visible else ""


## O painel acompanha a largura do texto.
func _ajustar(painel: PanelContainer, rotulo: Label) -> void:
	var fonte := rotulo.get_theme_font("font")
	var largura := fonte.get_string_size(rotulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22).x
	var quebra := largura > LARGURA_MAXIMA
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if quebra else TextServer.AUTOWRAP_OFF
	rotulo.custom_minimum_size = Vector2(LARGURA_MAXIMA if quebra else 0.0, 0.0)
	painel.offset_left = 0.0
	painel.offset_right = 0.0
	painel.reset_size()
