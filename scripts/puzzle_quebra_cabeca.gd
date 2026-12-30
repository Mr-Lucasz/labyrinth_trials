extends Node2D
## Nove peças fora de lugar: clicar em duas troca uma pela outra.

signal puzzle_concluido

const COR_NORMAL := Color(0.86, 0.8, 0.62)
const COR_SELECIONADA := Color(1.0, 0.85, 0.15)
const COR_CERTA := Color(0.55, 0.85, 0.45)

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
	_embaralhar()
	_colorir()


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


func _colorir() -> void:
	for i in pecas.size():
		var cor := COR_NORMAL
		if i == selecionada:
			cor = COR_SELECIONADA
		elif (_ativo or resolvido) and pecas[i].id_peca_atual == i:
			cor = COR_CERTA
		pecas[i].cor_fundo = cor
