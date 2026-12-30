extends Node2D
## Grade 3x3: cada linha usa uma única forma.

signal puzzle_concluido

var resolvido := false
var _ativo := false

@onready var slots: Array[Node] = $GridSlots.get_children()


func _ready() -> void:
	for slot in slots:
		slot.peca_interativa.forma_alterada.connect(verificar_solucao)
	_embaralhar()
	_atualizar_feedbacks()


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
		feedback.modulate = Color(1, 1, 1, 0.5)
