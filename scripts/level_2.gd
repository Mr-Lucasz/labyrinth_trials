extends Node2D
## Fase 2: três puzzles contra o relógio e o portal da arcada.

const TITULO := "Fase 2 — As Ruínas"
const PUZZLES: Array[String] = ["formas", "cores", "quebra"]
## Posição inicial do jogador, em coordenadas locais.
const INICIO := Vector2(87.9, -442)
const ESPERA_SAIDA := 0.8
## Acima do personagem, que tem z_index 100.
const Z_PUZZLE_ABERTO := 101
const DICAS := {
	"formas": "Cada linha usa uma única forma: círculos, quadrados, triângulos.",
	"cores": "Vaso, cristal e tapeçaria: siga as cores da esquerda para a direita.",
	"quebra": "Monte primeiro os cantos; peça verde está no lugar certo.",
}
const AVISO_PORTAL := "O portal abriu! Siga até o arco verde."

@export var puzzle_formas: Node2D
@export var puzzle_cores: Node2D
@export var puzzle_quebra_cabeca: Node2D

var resolvidos := {"formas": false, "cores": false, "quebra": false}
var tempo_restante := Global.TEMPO_FASE2
## Área do puzzle aberto, ou null fora do modo puzzle.
var em_puzzle: AreaPuzzle = null

var _puzzles: Dictionary = {}
var _saindo := false
var _quadro_entrada := 0
var _ultimo_segundo := -1

@onready var jogador: Jogador = $Jogador
@onready var portal: Portal = $Portal
@onready var camera = $Camera2D
@onready var hud = $HUD
@onready var pausa = $Pausa
@onready var areas: Array[Node] = [$ActivationArea, $ActivationAreaCores, $ActivationAreaQuebraCabeca]


func _ready() -> void:
	Global.fase_atual = 2
	_puzzles = {"formas": puzzle_formas, "cores": puzzle_cores, "quebra": puzzle_quebra_cabeca}
	jogador.position = INICIO
	jogador.alvo_mudou.connect(hud.mostrar_dica_interacao)
	jogador.aviso.connect(hud.mensagem)
	for qual in PUZZLES:
		_puzzles[qual].puzzle_concluido.connect(resolver.bind(qual))
		_puzzles[qual].set_interacao(false)
	puzzle_cores.errou.connect(camera.tremer.bind(8.0))
	for area: AreaPuzzle in areas:
		area.solicitado.connect(entrar_no_puzzle)
	portal.atravessado.connect(_vencer)
	hud.configurar(TITULO, _icones())
	if not Global.estado_fase2.is_empty():
		aplicar_estado(Global.estado_fase2)
	camera.reposicionar()
	hud.mensagem(TITULO)
	_mostrar_relogio()
	salvar_progresso()


func _process(delta: float) -> void:
	if _saindo:
		return
	Global.tempo_total += delta
	if esta_completa():
		return
	tempo_restante = maxf(tempo_restante - delta, 0.0)
	_mostrar_relogio()
	if tempo_restante <= 0.0:
		_perder()


func _physics_process(_delta: float) -> void:
	if _saindo:
		return
	if em_puzzle != null and Engine.get_physics_frames() > _quadro_entrada:
		if Input.is_action_just_pressed("interagir") or Input.is_action_just_pressed("pausar"):
			# Adiado para o jogador e a pausa não reagirem à mesma tecla.
			sair_do_puzzle.call_deferred()
	if Input.is_action_just_pressed("dica"):
		pedir_dica()


func esta_completa() -> bool:
	return resolvidos["formas"] and resolvidos["cores"] and resolvidos["quebra"]


func resolver(qual: String) -> void:
	if resolvidos[qual]:
		return
	resolvidos[qual] = true
	var puzzle: Node2D = _puzzles[qual]
	if not puzzle.resolvido:
		puzzle.restaurar_resolvido()
	Som.tocar("sucesso")
	hud.marcar_resolvido(PUZZLES.find(qual))
	salvar_progresso()
	if esta_completa():
		portal.ativar()
		hud.mensagem(AVISO_PORTAL, 6.0)
	else:
		hud.mensagem("Puzzle resolvido! Progresso salvo.")
	if em_puzzle != null and em_puzzle.puzzle == puzzle:
		var area := em_puzzle
		var tween := create_tween()
		tween.tween_interval(ESPERA_SAIDA)
		tween.tween_callback(func() -> void:
			if em_puzzle == area:
				sair_do_puzzle())


func entrar_no_puzzle(area: AreaPuzzle) -> void:
	if em_puzzle != null or _saindo or area.puzzle.resolvido:
		return
	em_puzzle = area
	_quadro_entrada = Engine.get_physics_frames()
	if camera.visao_geral:
		camera.alternar_mapa()
	jogador.travado = true
	jogador.limpar_alvo()
	jogador.modulate.a = 0.35
	camera.bloqueada = true
	pausa.bloqueada = true
	camera.focar(area.puzzle.global_position + area.deslocamento_foco, area.zoom_foco)
	area.puzzle.z_index = Z_PUZZLE_ABERTO
	area.puzzle.set_interacao(true)
	hud.mostrar_rodape(false)
	hud.mostrar_dica_interacao("[E] ou Esc para sair")


func sair_do_puzzle() -> void:
	if em_puzzle == null:
		return
	em_puzzle.puzzle.set_interacao(false)
	em_puzzle.puzzle.z_index = 0
	em_puzzle = null
	jogador.travado = false
	jogador.modulate.a = 1.0
	camera.soltar_foco()
	camera.bloqueada = false
	pausa.bloqueada = false
	hud.mostrar_rodape(true)
	hud.mostrar_dica_interacao("")


func salvar_progresso() -> void:
	Global.estado_fase2 = coletar_estado()
	Global.salvar()


func sair_para_menu() -> void:
	sair_do_puzzle()
	salvar_progresso()
	Transicao.trocar(Global.CENA_MENU)


func coletar_estado() -> Dictionary:
	return {
		"formas": resolvidos["formas"],
		"cores": resolvidos["cores"],
		"quebra": resolvidos["quebra"],
		"tempo_restante": tempo_restante,
		"jogador": [jogador.global_position.x, jogador.global_position.y],
	}


## Restaura sem sons e sem salvar.
func aplicar_estado(d: Dictionary) -> void:
	for qual in PUZZLES:
		resolvidos[qual] = bool(d.get(qual, false))
		if resolvidos[qual]:
			_puzzles[qual].restaurar_resolvido()
			hud.marcar_resolvido(PUZZLES.find(qual))
	# Quem volta sempre tem tempo para terminar.
	if d.has("tempo_restante"):
		tempo_restante = maxf(float(d["tempo_restante"]), Global.TEMPO_MINIMO_RETORNO)
	if d.has("jogador"):
		jogador.global_position = Vector2(float(d["jogador"][0]), float(d["jogador"][1]))
	if esta_completa():
		portal.ativar(false)


func pedir_dica() -> void:
	var escolhido := ""
	var menor := INF
	for i in PUZZLES.size():
		var qual := PUZZLES[i]
		var area: AreaPuzzle = areas[i]
		var distancia := jogador.pos_pes().distance_to(area.ponto_interacao(jogador.pos_pes()))
		if not resolvidos[qual] and distancia < menor:
			menor = distancia
			escolhido = qual
	if escolhido.is_empty():
		hud.mensagem("Tudo resolvido: procure a saída.")
		return
	hud.mensagem(Global.usar_dica("fase2/" + escolhido, DICAS[escolhido]), 6.0)


func _icones() -> Array:
	return [
		_recorte("res://assets/shapes (1) (4).png", Rect2(186, 193, 139, 125)),
		_recorte("res://assets/pinos.png", Rect2(32, 123, 318, 757)),
		load("res://assets/puzzle_janela/piece_1_1.png"),
	]


func _recorte(caminho: String, regiao: Rect2) -> AtlasTexture:
	var textura := AtlasTexture.new()
	textura.atlas = load(caminho)
	textura.region = regiao
	return textura


func _mostrar_relogio() -> void:
	var segundo := ceili(tempo_restante)
	var alerta := segundo <= 60
	hud.mostrar_tempo(Global.formatar_tempo(segundo), alerta)
	if segundo == _ultimo_segundo:
		return
	_ultimo_segundo = segundo
	if alerta and segundo > 0 and (segundo <= 10 or segundo % 10 == 0):
		Som.tocar("alerta")


func _perder() -> void:
	sair_do_puzzle()
	_travar_saida()
	camera.tremer(12.0)
	Som.tocar("derrota")
	salvar_progresso()
	Global.resultado = {"tipo": "derrota", "resolvidos": resolvidos.values().count(true)}
	Transicao.trocar(Global.CENA_FINAL)


func _vencer() -> void:
	_travar_saida()
	Global.estado_fase2 = coletar_estado()
	var posicao := Global.registrar_vitoria()
	Global.resultado = {"tipo": "vitoria", "tempo": Global.tempo_total, "posicao": posicao}
	Transicao.trocar(Global.CENA_FINAL)


func _travar_saida() -> void:
	_saindo = true
	jogador.travado = true
	camera.bloqueada = true
	pausa.bloqueada = true
