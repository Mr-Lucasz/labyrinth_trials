extends Control
## Volume, tela cheia e efeitos visuais. Usada na pausa e no menu.

signal fechado

@onready var _musica: HSlider = %Musica
@onready var _efeitos: HSlider = %Efeitos
@onready var _tela_cheia: CheckBox = %TelaCheia
@onready var _visuais: Button = %EfeitosVisuais
@onready var _voltar: Button = %Voltar


func _ready() -> void:
	_musica.value_changed.connect(Config.definir_musica)
	_efeitos.value_changed.connect(Config.definir_efeitos)
	_tela_cheia.toggled.connect(Config.definir_tela_cheia)
	_visuais.pressed.connect(_alternar_visuais)
	_voltar.pressed.connect(fechar)
	_tela_cheia.add_theme_icon_override("unchecked", _icone_caixa(false))
	_tela_cheia.add_theme_icon_override("checked", _icone_caixa(true))


func abrir() -> void:
	_musica.set_value_no_signal(Config.musica)
	_efeitos.set_value_no_signal(Config.efeitos)
	_tela_cheia.set_pressed_no_signal(Config.tela_cheia)
	_rotular()
	show()
	_musica.grab_focus()


func fechar() -> void:
	if not visible:
		return
	hide()
	Som.tocar("clique")
	fechado.emit()


func _alternar_visuais() -> void:
	Config.definir_efeitos_visuais("completos" if Config.efeitos_visuais == "reduzidos" else "reduzidos")
	Som.tocar("clique")
	_rotular()


func _rotular() -> void:
	_visuais.text = "Efeitos visuais: " + ("Reduzidos" if Config.efeitos_visuais == "reduzidos" else "Completos")


func _icone_caixa(marcada: bool) -> ImageTexture:
	var imagem := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(0.83, 0.78, 0.5))
	imagem.fill_rect(Rect2i(3, 3, 18, 18), Color(0.07, 0.08, 0.05))
	if marcada:
		imagem.fill_rect(Rect2i(6, 6, 12, 12), Color(0.96, 0.72, 0.13))
	return ImageTexture.create_from_image(imagem)
