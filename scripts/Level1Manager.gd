extends Node2D
## Fase 1: formas, números e setas; depois o portal.

const TITULO := "Fase 1 — A Masmorra"
const PUZZLES: Array[String] = ["formas", "numeros", "setas"]
const ICONES: Array[Texture2D] = [
	preload("res://assets/quadrado.png"),
	preload("res://assets/numero_um.png"),
	preload("res://assets/setaRedonda.png"),
]
const DICAS := {
	"formas": "Triângulo a sudoeste, círculo ao norte, quadrado a nordeste.",
	"numeros": "Comece pelo número pintado mais ao sul e termine no mais ao norte.",
	"setas": "Esquerda, cima, direita.",
}
const AVISO_ORDEM := "A ordem não está certa. Releia as pistas nas paredes."
const AVISO_PORTAL := "O portal abriu! Saia pelo sul e siga à direita."

var resolvidos := {"formas": false, "numeros": false, "setas": false}

var _saindo := false

@onready var jogador: Jogador = $Jogador
@onready var portal: Portal = $Portal
@onready var camera = $Camera2D
@onready var hud = $HUD
@onready var pausa = $Pausa
@onready var itens: Array[Node] = [$Triangulo, $Bola, $Quadrado, $Numero1, $Numero2, $Numero3]
@onready var slots_forma: Array[Node] = $Slots.get_children()
@onready var slots_numero: Array[Node] = $SlotsNumbers.get_children()
@onready var setas: Array[Node] = $ArrowSlots.get_children()


func _ready() -> void:
	Global.fase_atual = 1
	jogador.item_encaixado.connect(_ao_encaixar)
	jogador.alvo_mudou.connect(hud.mostrar_dica_interacao)
	jogador.aviso.connect(hud.mensagem)
	for seta: Seta in setas:
		seta.girada.connect(_ao_girar)
	portal.atravessado.connect(_ao_atravessar)
	hud.configurar(TITULO, ICONES)
	if not Global.estado_fase1.is_empty():
		aplicar_estado(Global.estado_fase1)
	camera.reposicionar()
	hud.mensagem(TITULO)
	salvar_progresso()


func _process(delta: float) -> void:
	if not _saindo:
		Global.tempo_total += delta
		hud.mostrar_tempo(Global.formatar_tempo(Global.tempo_total), false)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("dica") and not _saindo:
		pedir_dica()


func esta_completa() -> bool:
	return resolvidos["formas"] and resolvidos["numeros"] and resolvidos["setas"]


func resolver(qual: String) -> void:
	if resolvidos[qual]:
		return
	resolvidos[qual] = true
	_arrumar(qual)
	Som.tocar("sucesso")
	hud.marcar_resolvido(PUZZLES.find(qual))
	salvar_progresso()
	if esta_completa():
		portal.ativar()
		hud.mensagem(AVISO_PORTAL, 6.0)
	else:
		hud.mensagem("Puzzle resolvido! Progresso salvo.")


func salvar_progresso() -> void:
	Global.estado_fase1 = coletar_estado()
	Global.salvar()


func sair_para_menu() -> void:
	jogador.largar_sem_encaixe()
	salvar_progresso()
	Transicao.trocar(Global.CENA_MENU)


func coletar_estado() -> Dictionary:
	var posicoes := {}
	for item: Pickable in itens:
		var posicao := jogador.pos_pes() if item.carregado else item.global_position
		posicoes[String(item.name)] = [posicao.x, posicao.y]
	var ocupados := {}
	for slot: Slot in slots_forma + slots_numero:
		if slot.ocupante != null:
			ocupados[String(slot.name)] = String(slot.ocupante.name)
	var passos := {}
	for seta: Seta in setas:
		passos[String(seta.name)] = seta.passos
	return {
		"formas": resolvidos["formas"],
		"numeros": resolvidos["numeros"],
		"setas": resolvidos["setas"],
		"itens": posicoes,
		"slots": ocupados,
		"passos": passos,
		"jogador": [jogador.global_position.x, jogador.global_position.y],
	}


## Restaura sem sons e sem salvar.
func aplicar_estado(d: Dictionary) -> void:
	var posicoes: Dictionary = d.get("itens", {})
	for item: Pickable in itens:
		if posicoes.has(String(item.name)):
			item.global_position = _ponto(posicoes[String(item.name)])
	var ocupados: Dictionary = d.get("slots", {})
	for slot: Slot in slots_forma + slots_numero:
		var nome := str(ocupados.get(String(slot.name), ""))
		var item := get_node_or_null(nome) as Pickable if not nome.is_empty() else null
		if item != null and item.slot_atual == null and slot.aceita(item):
			slot.encaixar(item)
			if not slot.aceita_qualquer_numero:
				item.travado = true
	var passos: Dictionary = d.get("passos", {})
	for seta: Seta in setas:
		if passos.has(String(seta.name)):
			seta.definir_passos(int(passos[String(seta.name)]))
	for qual in PUZZLES:
		resolvidos[qual] = bool(d.get(qual, false))
		if resolvidos[qual]:
			_arrumar(qual)
			hud.marcar_resolvido(PUZZLES.find(qual))
	if d.has("jogador"):
		jogador.global_position = _ponto(d["jogador"])
	if esta_completa():
		portal.ativar(false)


func pedir_dica() -> void:
	var pontos := {
		"formas": $PainelFormas/Formas.global_position,
		"numeros": $SlotsNumbers/Slot_2.global_position,
		"setas": $ArrowSlots/Seta2.global_position,
	}
	var escolhido := ""
	var menor := INF
	for qual in PUZZLES:
		var distancia := jogador.pos_pes().distance_to(pontos[qual])
		if not resolvidos[qual] and distancia < menor:
			menor = distancia
			escolhido = qual
	if escolhido.is_empty():
		hud.mensagem("Tudo resolvido: procure a saída.")
		return
	hud.mensagem(Global.usar_dica("fase1/" + escolhido, DICAS[escolhido]), 6.0)


## Coloca um puzzle resolvido na posição certa e trava as peças.
func _arrumar(qual: String) -> void:
	if qual == "setas":
		for seta: Seta in setas:
			if not seta.correta():
				seta.definir_passos(seta.passos_alvo)
			seta.travado = true
		return
	var slots := slots_forma if qual == "formas" else slots_numero
	for slot: Slot in slots:
		if not slot.correto():
			slot.liberar()
			for item: Pickable in itens:
				if item.item_type == slot.slot_type:
					if item.slot_atual != null:
						item.slot_atual.liberar()
					slot.encaixar(item)
		slot.ocupante.travado = true


func _ao_encaixar(item: Pickable, slot: Slot) -> void:
	if not slot.aceita_qualquer_numero:
		item.travado = true
		if slots_forma.all(func(s: Slot) -> bool: return s.correto()):
			resolver("formas")
		return
	if not slots_numero.all(func(s: Slot) -> bool: return s.ocupante != null):
		return
	if slots_numero.all(func(s: Slot) -> bool: return s.correto()):
		resolver("numeros")
		return
	Som.tocar("erro")
	camera.tremer(8.0)
	for numero: Slot in slots_numero:
		numero.piscar_erro()
		numero.ocupante.piscar_erro()
	hud.mensagem(AVISO_ORDEM, 4.0)


func _ao_girar() -> void:
	if setas.all(func(s: Seta) -> bool: return s.correta()):
		resolver("setas")


func _ao_atravessar() -> void:
	_saindo = true
	jogador.travado = true
	camera.bloqueada = true
	pausa.bloqueada = true
	salvar_progresso()
	Global.fase_atual = 2
	Global.salvar()
	Transicao.trocar(Global.CENA_FASE2)


func _ponto(valor: Array) -> Vector2:
	return Vector2(float(valor[0]), float(valor[1]))
