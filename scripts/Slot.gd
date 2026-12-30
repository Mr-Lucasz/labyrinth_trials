class_name Slot
extends Area2D
## Lugar onde um item é encaixado. Só guarda posição e desenho (sem colisão).

const TAMANHO_NUMERO := Vector2(190, 215)
const TAMANHO_FORMA := Vector2(150, 128)
const COR := Color(0.14, 0.17, 0.05, 0.8)
const COR_DESTAQUE := Color(0.94, 0.99, 0.74, 0.95)
const COR_ERRO := Color(0.85, 0.2, 0.15, 0.85)

@export var slot_type: String = ""
@export var aceita_qualquer_numero := false

var ocupante: Pickable = null

var _destacado := false
var _erro := false


func _ready() -> void:
	add_to_group("slot")
	queue_redraw()


func aceita(item: Pickable) -> bool:
	if ocupante != null:
		return false
	if aceita_qualquer_numero:
		return not item.eh_forma()
	return item.item_type == slot_type


func encaixar(item: Pickable) -> void:
	ocupante = item
	item.slot_atual = self
	item.global_position = global_position


func liberar() -> void:
	if ocupante != null:
		ocupante.slot_atual = null
		ocupante = null


func correto() -> bool:
	return ocupante != null and ocupante.item_type == slot_type


func set_destaque(ativo: bool) -> void:
	_destacado = ativo
	queue_redraw()


func piscar_erro() -> void:
	_erro = true
	queue_redraw()
	var tween := create_tween()
	tween.tween_interval(0.4)
	tween.tween_callback(func() -> void:
		_erro = false
		queue_redraw())


func _draw() -> void:
	if not aceita_qualquer_numero:
		# O painel das formas já está desenhado; só o contorno no destaque.
		if _destacado:
			draw_rect(Rect2(-TAMANHO_FORMA / 2.0, TAMANHO_FORMA), COR_DESTAQUE, false, 6.0)
		return
	var area := Rect2(-TAMANHO_NUMERO / 2.0, TAMANHO_NUMERO)
	if _erro:
		draw_rect(area.grow(10.0), COR_ERRO)
	var cor := COR_DESTAQUE if _destacado else COR
	var cantos: Array[Vector2] = [
		area.position, Vector2(area.end.x, area.position.y),
		area.end, Vector2(area.position.x, area.end.y)]
	for i in cantos.size():
		draw_dashed_line(cantos[i], cantos[(i + 1) % cantos.size()], cor, 8.0, 22.0)
