extends CanvasLayer
## Menu de pausa. A fase (nó pai) oferece salvar_progresso() e sair_para_menu().

## As capturas de tela desligam isto para a janela sem foco não pausar.
static var pausar_ao_perder_foco := true

var aberta := false
## Verdadeiro no modo puzzle, em que Esc sai do puzzle.
var bloqueada := false

@onready var _raiz: Control = $Raiz
@onready var _menu: Control = %Menu
@onready var _continuar: Button = %Continuar
@onready var _configuracoes: Control = %Configuracoes


func _ready() -> void:
	_raiz.hide()
	_continuar.pressed.connect(fechar)
	%AbrirConfiguracoes.pressed.connect(_abrir_configuracoes)
	%Checkpoint.pressed.connect(_voltar_ao_checkpoint)
	%SalvarSair.pressed.connect(_salvar_e_sair)
	_configuracoes.fechado.connect(_fechou_configuracoes)


func _physics_process(_delta: float) -> void:
	if not Input.is_action_just_pressed("pausar") or (bloqueada and not aberta) or Transicao.ocupado:
		return
	if not aberta:
		abrir()
	elif _configuracoes.visible:
		_configuracoes.fechar()
	else:
		fechar()


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_APPLICATION_FOCUS_OUT and pausar_ao_perder_foco:
		# Vale também no modo puzzle, para o relógio não correr com a janela fora de foco.
		if is_node_ready() and not aberta and not Transicao.ocupado and DisplayServer.get_name() != "headless":
			abrir()


func abrir() -> void:
	aberta = true
	get_tree().paused = true
	_raiz.show()
	_menu.show()
	_configuracoes.hide()
	_continuar.grab_focus()


func fechar() -> void:
	aberta = false
	_raiz.hide()
	get_tree().paused = false


func _abrir_configuracoes() -> void:
	Som.tocar("clique")
	_menu.hide()
	_configuracoes.abrir()


func _fechou_configuracoes() -> void:
	_menu.show()
	_continuar.grab_focus()


func _voltar_ao_checkpoint() -> void:
	# O tempo gasto não volta, para o checkpoint não melhorar o ranking.
	var tempo := Global.tempo_total
	if not Global.carregar_save(Global.caminho_save(Global.player_nickname)):
		return
	Global.tempo_total = maxf(Global.tempo_total, tempo)
	fechar()
	Transicao.trocar(Global.cena_da_fase())


func _salvar_e_sair() -> void:
	fechar()
	get_parent().sair_para_menu()
