class_name Slot
extends Area2D
## Lugar onde um item é encaixado. Só guarda posição e desenho (sem colisão).

@export var slot_type: String = ""
@export var aceita_qualquer_numero := false

var ocupante: Pickable = null

var _destacado := false
var _erro := false


func _ready() -> void:
	add_to_group("slot")
	material = Arte.sem_luz()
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
	var textura: Texture2D
	if aceita_qualquer_numero:
		var estado := "erro" if _erro else ("destaque" if _destacado else "normal")
		textura = Arte.tex("itens/slot_numero_%s.png" % estado)
	elif _destacado:
		# O painel das formas já mostra o rebaixo; aqui só o contorno.
		textura = Arte.tex("itens/slot_%s_destaque.png" % slot_type.to_lower())
	else:
		return
	var tam := textura.get_size() * Arte.U
	var canto := Arte.na_grade(global_position - tam / 2.0)
	draw_set_transform_matrix(global_transform.affine_inverse())
	draw_texture_rect(textura, Rect2(canto, tam), false)
