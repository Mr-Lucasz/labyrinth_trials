extends Control
## Volume e tela cheia. Usada na pausa e no menu.

signal fechado

@onready var _musica: HSlider = %Musica
@onready var _efeitos: HSlider = %Efeitos
@onready var _tela_cheia: CheckBox = %TelaCheia
@onready var _voltar: Button = %Voltar


func _ready() -> void:
	_musica.value_changed.connect(Config.definir_musica)
	_efeitos.value_changed.connect(Config.definir_efeitos)
	_tela_cheia.toggled.connect(Config.definir_tela_cheia)
	_voltar.pressed.connect(fechar)
	_tela_cheia.add_theme_icon_override("unchecked", _icone_caixa(false))
	_tela_cheia.add_theme_icon_override("checked", _icone_caixa(true))


func abrir() -> void:
	_musica.set_value_no_signal(Config.musica)
	_efeitos.set_value_no_signal(Config.efeitos)
	_tela_cheia.set_pressed_no_signal(Config.tela_cheia)
	show()
	_musica.grab_focus()


func fechar() -> void:
	if not visible:
		return
	hide()
	Som.tocar("clique")
	fechado.emit()


func _icone_caixa(marcada: bool) -> ImageTexture:
	var imagem := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(0.937, 0.988, 0.741))
	imagem.fill_rect(Rect2i(3, 3, 16, 16), Color(0.106, 0.149, 0.063))
	if marcada:
		imagem.fill_rect(Rect2i(6, 6, 10, 10), Color(0.937, 0.988, 0.741))
	return ImageTexture.create_from_image(imagem)
