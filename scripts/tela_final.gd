extends Control
## Vitória ou derrota, conforme Global.resultado.

@onready var _titulo: Label = %Titulo
@onready var _info: Label = %Info
@onready var _principal: Button = %Principal
@onready var _menu: Button = %MenuPrincipal
@onready var _caixa: Control = %Caixa
@onready var _ranking: Control = %PainelRanking
@onready var _enfeites: Node2D = %Enfeites
@onready var _fundo: TextureRect = $Fundo

var _derrota := false


func _ready() -> void:
	_derrota = Global.resultado.get("tipo", "") == "derrota"
	if _derrota:
		_titulo.text = "O tempo acabou"
		_info.text = "Puzzles resolvidos: %d de 3" % int(Global.resultado.get("resolvidos", 0))
		_principal.text = "Tentar de novo"
	else:
		_titulo.text = "Você venceu o labirinto!"
		_info.text = "Tempo total: %s\nPosição no ranking: %dº" % [
			Global.formatar_tempo(float(Global.resultado.get("tempo", 0.0))),
			int(Global.resultado.get("posicao", 0))]
		_principal.text = "Ranking"
	if _derrota:
		_fundo.texture = Arte.tex("interface/derrota_fundo.png")
	_enfeites.mostrar("derrota" if _derrota else "vitoria")
	_principal.pressed.connect(_ao_principal)
	_menu.pressed.connect(func() -> void:
		Som.tocar("clique")
		Transicao.trocar(Global.CENA_MENU))
	_ranking.fechado.connect(_fechou_ranking)
	_principal.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _ranking.visible:
		_ranking.fechar()
		get_viewport().set_input_as_handled()


func _ao_principal() -> void:
	Som.tocar("clique")
	if not _derrota:
		_caixa.hide()
		_ranking.abrir()
		return
	if Global.carregar_save(Global.caminho_save(Global.player_nickname)):
		Transicao.trocar(Global.cena_da_fase())
	else:
		Transicao.trocar(Global.CENA_MENU)


func _fechou_ranking() -> void:
	_caixa.show()
	_principal.grab_focus()
