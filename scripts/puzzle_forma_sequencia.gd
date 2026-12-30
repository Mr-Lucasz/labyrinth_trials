extends Node2D
## Grade 3x3: cada linha usa uma única forma.

signal puzzle_concluido

## Casas da moldura, em pixels de arte a partir do centro dela.
const COLUNA := 26.0
const LINHA := 21.0
const PRIMEIRA_LINHA := -23.0
const CASA := Vector2(110, 100)

var resolvido := false
var _ativo := false

@onready var slots: Array[Node] = $GridSlots.get_children()


func _ready() -> void:
	_montar_arte()
	for slot in slots:
		slot.peca_interativa.forma_alterada.connect(verificar_solucao)
	_embaralhar()
	_atualizar_feedbacks()


## Casas, formas e áreas de clique vão para onde a moldura as desenha.
func _montar_arte() -> void:
	var moldura: Sprite2D = $GridSprite
	moldura.material = Arte.sem_luz()
	Arte.ajustar(moldura)
	var forma := RectangleShape2D.new()
	forma.size = CASA
	for i in slots.size():
		var slot: Node2D = slots[i]
		var centro := moldura.global_position + Vector2((i % 3 - 1) * COLUNA, PRIMEIRA_LINHA + (i / 3) * LINHA) * Arte.U
		slot.global_transform = Transform2D(0.0, centro)
		var peca: Node2D = slot.get_node("forma_interativa")
		peca.global_transform = Transform2D(0.0, centro)
		(peca.get_node("CollisionShape2D") as CollisionShape2D).shape = forma
		var sprite: Sprite2D = peca.get_node("Sprite2D")
		sprite.material = Arte.sem_luz()
		Arte.ajustar(sprite)
		var certo: Sprite2D = slot.get_node("FeedbackSprite")
		certo.material = Arte.sem_luz()
		Arte.ajustar(certo, centro)


func set_interacao(ativo: bool) -> void:
	_ativo = ativo and not resolvido
	for slot in slots:
		slot.peca_interativa.set_interativo(_ativo)
	_atualizar_feedbacks()


func restaurar_resolvido() -> void:
	resolvido = true
	for slot in slots:
		slot.peca_interativa.forma_atual = slot.forma_correta
	set_interacao(false)


func verificar_solucao() -> void:
	if resolvido:
		return
	_atualizar_feedbacks()
	if _esta_certo():
		resolvido = true
		set_interacao(false)
		puzzle_concluido.emit()


func _embaralhar() -> void:
	var formas: Array = []
	for slot in slots:
		formas.append(slot.forma_correta)
	var certas := formas.duplicate()
	while formas == certas:
		formas.shuffle()
	for i in slots.size():
		slots[i].peca_interativa.forma_atual = formas[i]


func _esta_certo() -> bool:
	return slots.all(func(slot: Node) -> bool: return slot.peca_interativa.forma_atual == slot.forma_correta)


func _atualizar_feedbacks() -> void:
	for slot in slots:
		var feedback: Sprite2D = slot.get_node("FeedbackSprite")
		feedback.visible = (_ativo or resolvido) and slot.peca_interativa.forma_atual == slot.forma_correta
