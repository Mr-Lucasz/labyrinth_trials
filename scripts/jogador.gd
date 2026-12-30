class_name Jogador
extends CharacterBody2D
## O jogador anda, carrega e interage. Regras de puzzle ficam nas fases.

signal item_encaixado(item: Pickable, slot: Slot)
signal alvo_mudou(dica: String)
signal aviso(texto: String)

const VEL_ANDAR := 420.0
const VEL_CORRER := 640.0
const ACELERACAO := 3200.0
const ATRITO := 4200.0
const FATOR_CARREGANDO := 0.85
const PES := Vector2(0, 96)
## Distância entre a base de um objeto e o y usado para ordená-lo com o jogador.
const ORDEM := 100.0
const ALCANCE_SLOT := 190.0
const DISTANCIA_SOLTAR := 80.0
const RAIO_ITEM := 40.0
const MASCARA_MUNDO := 2
const MASCARA_ITENS := 4
## Os passos saem nos quadros de contato da caminhada.
const QUADROS_DE_PASSO: Array[int] = [0, 4]
const INTERVALO_MINIMO_PASSO := 0.18
## Canto do sprite 32x58 em relação à posição do jogador (linha dos pés = 56).
const CANTO_SPRITE := Vector2(-80, -162)

## Sem movimento nem interação.
var travado := false
var carregado: Pickable = null
## Objeto interativo atual.
var alvo: Node2D = null
var olhando := Vector2.DOWN

var _dica := ""
var _desde_passo := 0.0

var _sombra: Sprite2D

@onready var _anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var _detector: Area2D = $PickupDetector
@onready var _mao: Marker2D = $Mao


func _ready() -> void:
	_anim.frame_changed.connect(_soar_passo)
	var sombra := Sprite2D.new()
	sombra.texture = Arte.tex("aderecos/sombra_jogador.png")
	sombra.z_as_relative = false
	sombra.z_index = Cenario.Z_SOMBRA
	add_child(sombra)
	Arte.ajustar(sombra, global_position + Vector2(5.0, 112.0))
	_sombra = sombra
	_animar()


## O desenho fica na grade de arte mesmo com o corpo em posição quebrada.
func _process(_delta: float) -> void:
	_anim.global_position = Arte.na_grade(global_position + CANTO_SPRITE)
	_sombra.global_position = Arte.na_grade(global_position + Vector2(5.0, 112.0))


func _physics_process(delta: float) -> void:
	if travado:
		velocity = Vector2.ZERO
		_animar()
		_definir_alvo(null, "")
		_levar_item()
		return

	var direcao := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	var correndo := Input.is_action_pressed("correr")
	var velocidade := VEL_CORRER if correndo else VEL_ANDAR
	if carregado != null:
		velocidade *= FATOR_CARREGANDO
	var taxa := ACELERACAO if direcao != Vector2.ZERO else ATRITO
	velocity = velocity.move_toward(direcao * velocidade, taxa * delta)
	move_and_slide()

	if direcao != Vector2.ZERO:
		if absf(direcao.x) > absf(direcao.y):
			olhando = Vector2.RIGHT if direcao.x > 0.0 else Vector2.LEFT
		else:
			olhando = Vector2.DOWN if direcao.y > 0.0 else Vector2.UP
	_animar()
	_desde_passo += delta
	_levar_item()
	_atualizar_alvo()
	if Input.is_action_just_pressed("interagir"):
		_interagir()


## Tira o destaque e a dica do alvo atual.
func limpar_alvo() -> void:
	_definir_alvo(null, "")


func pos_pes() -> Vector2:
	return global_position + PES


func pegar(item: Pickable) -> void:
	if carregado != null:
		return
	item.ser_pego()
	carregado = item
	_levar_item()
	Som.tocar("pegar")


func soltar() -> void:
	if carregado == null:
		return
	var item := carregado
	var slot := _slot_para(item)
	if slot != null:
		carregado = null
		item.deixar_no_chao(slot.global_position)
		slot.encaixar(item)
		Som.tocar("encaixe")
		item_encaixado.emit(item, slot)
		return
	if item.eh_forma() and _ha_slot_de_forma_vazio():
		aviso.emit("Essa forma não encaixa aqui.")
	_largar()
	Som.tocar("soltar")


## Usado antes de salvar e sair.
func largar_sem_encaixe() -> void:
	if carregado != null:
		_largar()


func _interagir() -> void:
	if carregado != null:
		soltar()
	elif alvo != null and is_instance_valid(alvo):
		alvo.interagir(self)


func _largar() -> void:
	var item := carregado
	carregado = null
	item.deixar_no_chao(_posicao_de_soltar())


func _levar_item() -> void:
	if carregado != null:
		carregado.global_position = _mao.global_position


func _atualizar_alvo() -> void:
	if carregado != null:
		var slot := _slot_para(carregado)
		_definir_alvo(slot, "[E] Encaixar" if slot != null else "[E] Soltar")
		return
	var pes := pos_pes()
	var melhor: Node2D = null
	var menor := INF
	var candidatos: Array = []
	candidatos.append_array(_detector.get_overlapping_bodies())
	candidatos.append_array(_detector.get_overlapping_areas())
	for objeto: Node2D in candidatos:
		if not objeto.has_method("pode_interagir") or not objeto.pode_interagir(self):
			continue
		var ponto := objeto.global_position
		if objeto.has_method("ponto_interacao"):
			ponto = objeto.ponto_interacao(pes)
		if objeto is PhysicsBody2D and _parede_entre(pes, ponto):
			continue
		var distancia := pes.distance_squared_to(ponto)
		if distancia < menor:
			menor = distancia
			melhor = objeto
	_definir_alvo(melhor, melhor.texto_dica() if melhor != null else "")


func _definir_alvo(novo: Node2D, dica: String) -> void:
	if alvo != null and not is_instance_valid(alvo):
		alvo = null
	if novo != alvo:
		if alvo != null:
			alvo.set_destaque(false)
		alvo = novo
		if alvo != null:
			alvo.set_destaque(true)
	if dica != _dica:
		_dica = dica
		alvo_mudou.emit(dica)


func _slot_para(item: Pickable) -> Slot:
	var melhor: Slot = null
	var menor := ALCANCE_SLOT
	for slot: Slot in get_tree().get_nodes_in_group("slot"):
		var distancia := pos_pes().distance_to(slot.global_position)
		if distancia <= menor and slot.aceita(item):
			menor = distancia
			melhor = slot
	return melhor


func _ha_slot_de_forma_vazio() -> bool:
	for slot: Slot in get_tree().get_nodes_in_group("slot"):
		if slot.aceita_qualquer_numero or slot.ocupante != null:
			continue
		if pos_pes().distance_to(slot.global_position) <= ALCANCE_SLOT:
			return true
	return false


## À frente, depois aos lados e nas diagonais; por último, nos próprios pés.
func _posicao_de_soltar() -> Vector2:
	var pes := pos_pes()
	var direcoes: Array[Vector2] = [olhando]
	for direcao: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		if direcao != olhando:
			direcoes.append(direcao)
	for direcao: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		direcoes.append(direcao.normalized())
	var candidatos: Array[Vector2] = []
	for direcao in direcoes:
		candidatos.append(pes + direcao * DISTANCIA_SOLTAR)
	candidatos.append(pes)
	# Primeiro tenta não ficar em cima de outro item.
	for evitar_itens: bool in [true, false]:
		for ponto in candidatos:
			if _parede_entre(pes, ponto) or _circulo_ocupado(ponto, MASCARA_MUNDO):
				continue
			if evitar_itens and _circulo_ocupado(ponto, MASCARA_ITENS):
				continue
			return ponto
	return pes


func _parede_entre(de: Vector2, ate: Vector2) -> bool:
	if de.is_equal_approx(ate):
		return false
	var raio := PhysicsRayQueryParameters2D.create(de, ate, MASCARA_MUNDO)
	return not get_world_2d().direct_space_state.intersect_ray(raio).is_empty()


func _circulo_ocupado(ponto: Vector2, mascara: int) -> bool:
	var forma := CircleShape2D.new()
	forma.radius = RAIO_ITEM
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.transform = Transform2D(0.0, ponto)
	consulta.collision_mask = mascara
	return not get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func _animar() -> void:
	var sentido := "baixo"
	if olhando == Vector2.UP:
		sentido = "cima"
	elif olhando == Vector2.LEFT:
		sentido = "esquerda"
	elif olhando == Vector2.RIGHT:
		sentido = "direita"
	var rapidez := velocity.length()
	var andando := rapidez > 10.0 and not travado
	var nome := "%s%s_%s" % ["carregar_" if carregado != null else "",
			"andar" if andando else "parado", sentido]
	_anim.speed_scale = maxf(rapidez / VEL_ANDAR, 0.6) if andando else 1.0
	if _anim.animation != StringName(nome) or not _anim.is_playing():
		_anim.play(nome)


func _soar_passo() -> void:
	if not String(_anim.animation).contains("andar") or not QUADROS_DE_PASSO.has(_anim.frame):
		return
	if get_real_velocity().length() < 60.0 or _desde_passo < INTERVALO_MINIMO_PASSO:
		return
	_desde_passo = 0.0
	Som.tocar("passo")
