extends Node2D
## Nove peças fora de lugar: clicar em duas troca uma pela outra.

signal puzzle_concluido

## Passo entre as peças, em pixels de arte.
const PASSO_PECA := Vector2(24, 23)
const AREA_PECA := Vector2(118, 112)

var resolvido := false
## Índice da peça marcada, ou -1.
var selecionada := -1
## Peças na ordem linha * 3 + coluna.
var pecas: Array[Node] = []

var _ativo := false


func _ready() -> void:
	pecas.resize(9)
	for slot in $SlotsContainer.get_children():
		var partes := String(slot.name).split("_")
		var indice := int(partes[1]) * 3 + int(partes[2])
		pecas[indice] = slot.peca
		slot.peca.clicada.connect(selecionar.bind(indice))
	_montar_arte()
	_embaralhar()
	_colorir()


## Peças e áreas de clique vão para as casas desenhadas na moldura.
func _montar_arte() -> void:
	var moldura: Sprite2D = $Sprite2D
	moldura.material = Arte.sem_luz()
	Arte.ajustar(moldura)
	var forma := RectangleShape2D.new()
	forma.size = AREA_PECA
	for i in pecas.size():
		var peca: Area2D = pecas[i]
		var centro := moldura.global_position + Vector2(i % 3 - 1, i / 3 - 1) * PASSO_PECA * Arte.U
		peca.global_transform = Transform2D(0.0, centro)
		(peca.get_node("CollisionShape2D") as CollisionShape2D).shape = forma
		for nome: String in ["Sprite2D", "FeedbackSprite"]:
			var sprite: Sprite2D = peca.get_node(nome)
			sprite.material = Arte.sem_luz()
			Arte.ajustar(sprite, centro)


func selecionar(indice: int) -> void:
	if resolvido or not _ativo:
		return
	if selecionada < 0:
		selecionada = indice
		Som.tocar("clique")
	elif selecionada == indice:
		selecionada = -1
		Som.tocar("clique")
	else:
		var troca: int = pecas[indice].id_peca_atual
		pecas[indice].id_peca_atual = pecas[selecionada].id_peca_atual
		pecas[selecionada].id_peca_atual = troca
		selecionada = -1
		Som.tocar("girar")
	if _esta_certo():
		resolvido = true
		_desligar()
		puzzle_concluido.emit()
	_colorir()


func set_interacao(ativo: bool) -> void:
	if resolvido:
		return
	_ativo = ativo
	for peca in pecas:
		peca.set_interativo(ativo)
	if not ativo:
		selecionada = -1
	_colorir()


func restaurar_resolvido() -> void:
	resolvido = true
	for i in pecas.size():
		pecas[i].id_peca_atual = i
	_desligar()
	_colorir()


func _desligar() -> void:
	_ativo = false
	selecionada = -1
	for peca in pecas:
		peca.set_interativo(false)


func _embaralhar() -> void:
	var ordem := range(9)
	while range(9).any(func(i: int) -> bool: return ordem[i] == i):
		ordem.shuffle()
	for i in 9:
		pecas[i].id_peca_atual = ordem[i]


func _esta_certo() -> bool:
	return range(9).all(func(i: int) -> bool: return pecas[i].id_peca_atual == i)


## Resolvido: a paisagem inteira num só sprite (sem emendas) e uma borda verde por fora.
func _mostrar_inteira() -> void:
	for peca in pecas:
		peca.marcar(false, false)
		peca.get_node("Sprite2D").hide()
	if has_node("Figura"):
		return
	var moldura: Sprite2D = $Sprite2D
	for par: Array in [["Figura", "pecas"], ["Pronto", "quebra_pronto"]]:
		var sprite := Sprite2D.new()
		sprite.name = par[0]
		sprite.texture = Arte.tex("puzzles/%s.png" % par[1])
		sprite.material = Arte.sem_luz()
		add_child(sprite)
		Arte.ajustar(sprite, moldura.global_position)


func _colorir() -> void:
	if resolvido:
		_mostrar_inteira()
		return
	for i in pecas.size():
		var certa: bool = (_ativo or resolvido) and pecas[i].id_peca_atual == i
		pecas[i].marcar(i == selecionada, certa and i != selecionada)
