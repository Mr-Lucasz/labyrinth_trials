extends Control
## Os 10 melhores tempos. Usado no menu e na tela final.

signal fechado

const MELHORES := 10
const ANTIGOS := 5

@onready var lista: ItemList = %Lista
@onready var _voltar: Button = %Voltar


func _ready() -> void:
	_voltar.pressed.connect(fechar)


func abrir() -> void:
	lista.clear()
	var ranking := Global.load_ranking()
	if ranking.is_empty():
		_linha("Nenhum tempo registrado ainda.")
	for i in mini(ranking.size(), MELHORES):
		_linha(_texto(i, ranking[i]))
	var antigos := Global.load_ranking_antigo()
	if not antigos.is_empty():
		_linha("")
		_linha("Recordes antigos (só fase 1)")
		for i in mini(antigos.size(), ANTIGOS):
			_linha(_texto(i, antigos[i]))
	show()
	_voltar.grab_focus()


func fechar() -> void:
	if not visible:
		return
	hide()
	Som.tocar("clique")
	fechado.emit()


func _texto(i: int, entrada: Dictionary) -> String:
	return "%d. %s — %s" % [i + 1, str(entrada["nickname"]).to_upper(), Global.formatar_tempo(entrada["time"])]


func _linha(texto: String) -> void:
	lista.add_item(texto, null, false)
