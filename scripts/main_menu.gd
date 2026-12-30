extends Control
## Menu principal e seus painéis.

const FUNDO_PAINEL := preload("res://arte/interface/menu_painel_fundo.png")

@onready var _principal: Control = %Principal
@onready var _fundo: TextureRect = $Fundo
@onready var _vivo: Node2D = $Vivo
@onready var _fundo_menu: Texture2D = _fundo.texture
@onready var _novo: Button = %ButtonNovo
@onready var _carregar: Button = %ButtonCarregar
@onready var _painel_novo: Control = %PainelNovo
@onready var _apelido: LineEdit = %Apelido
@onready var _erro: Label = %Erro
@onready var _painel_confirmar: Control = %PainelConfirmar
@onready var _painel_carregar: Control = %PainelCarregar
@onready var _lista_saves: ItemList = %ListaSaves
@onready var _erro_carregar: Label = %ErroCarregar
@onready var _painel_ranking: Control = %PainelRanking
@onready var _configuracoes: Control = %Configuracoes
@onready var _painel_sobre: Control = %PainelSobre

var _saves: Array[Dictionary] = []
var _botao_de_volta: Button


func _ready() -> void:
	_novo.pressed.connect(_abrir_novo)
	_carregar.pressed.connect(_abrir_carregar)
	%ButtonRanking.pressed.connect(func() -> void:
		_abrir(%ButtonRanking)
		_painel_ranking.abrir())
	%ButtonConfiguracoes.pressed.connect(func() -> void:
		_abrir(%ButtonConfiguracoes)
		_configuracoes.abrir())
	%ButtonSobre.pressed.connect(func() -> void:
		_abrir(%ButtonSobre)
		_painel_sobre.show()
		%FecharSobre.grab_focus())
	%ButtonSair.pressed.connect(func() -> void: get_tree().quit())

	%Confirmar.pressed.connect(_confirmar_apelido)
	_apelido.text_submitted.connect(func(_texto: String) -> void: _confirmar_apelido())
	%VoltarNovo.pressed.connect(_voltar)
	%NaoApagar.pressed.connect(_voltar_ao_apelido)
	%SimApagar.pressed.connect(_comecar)
	%AbrirSave.pressed.connect(_carregar_selecionado)
	_lista_saves.item_activated.connect(func(_i: int) -> void: _carregar_selecionado())
	%VoltarCarregar.pressed.connect(_voltar)
	%FecharSobre.pressed.connect(_voltar)
	_painel_ranking.fechado.connect(_voltar)
	_configuracoes.fechado.connect(_voltar)

	_atualizar_carregar()
	_novo.grab_focus()


## Esc fecha o painel aberto.
func _input(event: InputEvent) -> void:
	if _principal.visible or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _painel_confirmar.visible:
		_voltar_ao_apelido()
	else:
		_voltar()


func _atualizar_carregar() -> void:
	_saves = Global.listar_saves()
	_carregar.disabled = _saves.is_empty()
	_carregar.focus_mode = Control.FOCUS_NONE if _saves.is_empty() else Control.FOCUS_ALL


func _abrir(origem: Button) -> void:
	Som.tocar("clique")
	_botao_de_volta = origem
	_principal.hide()
	_compor(true)


func _voltar() -> void:
	for painel: Control in [_painel_novo, _painel_confirmar, _painel_carregar, _painel_sobre,
			_painel_ranking, _configuracoes]:
		painel.hide()
	_principal.show()
	_compor(false)
	_atualizar_carregar()
	if _botao_de_volta != null:
		_botao_de_volta.grab_focus()


## Com um painel aberto, sai a coluna de madeira e o fundo fica centralizado.
func _compor(com_painel: bool) -> void:
	_fundo.texture = FUNDO_PAINEL if com_painel else _fundo_menu
	_vivo.mostrar("painel" if com_painel else "menu")


func _abrir_novo() -> void:
	_abrir(_novo)
	_erro.text = ""
	_apelido.text = Global.player_nickname
	_painel_novo.show()
	_apelido.grab_focus()
	_apelido.caret_column = _apelido.text.length()


func _voltar_ao_apelido() -> void:
	_painel_confirmar.hide()
	_painel_novo.show()
	_apelido.grab_focus()


func _confirmar_apelido() -> void:
	var nome := Global.limpar_apelido(_apelido.text)
	if nome.is_empty():
		_erro.text = "Digite um apelido com letras ou números."
		Som.tocar("erro")
		_apelido.grab_focus()
		return
	_apelido.text = nome
	if Global.existe_save(nome):
		%TextoConfirmar.text = "Já existe um jogo salvo de \"%s\".\nComeçar de novo apaga esse progresso." % nome
		_painel_novo.hide()
		_painel_confirmar.show()
		%NaoApagar.grab_focus()
		return
	_comecar()


func _comecar() -> void:
	Som.tocar("clique")
	Global.novo_jogo(_apelido.text)
	Transicao.trocar(Global.CENA_FASE1)


func _abrir_carregar() -> void:
	_abrir(_carregar)
	_atualizar_carregar()
	_erro_carregar.text = ""
	_lista_saves.clear()
	for save in _saves:
		_lista_saves.add_item("%s — Fase %d — %d/3" % [save["apelido"], save["fase"], save["resolvidos"]])
	_painel_carregar.show()
	if not _saves.is_empty():
		_lista_saves.select(0)
	_lista_saves.grab_focus()


func _carregar_selecionado() -> void:
	var selecionados := _lista_saves.get_selected_items()
	if selecionados.is_empty():
		return
	if not Global.carregar_save(_saves[selecionados[0]]["caminho"]):
		_erro_carregar.text = "Não foi possível ler esse save."
		return
	Som.tocar("clique")
	Transicao.trocar(Global.cena_da_fase())
