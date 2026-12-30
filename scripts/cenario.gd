class_name Cenario
extends Node2D
## Monta o cenário de uma fase a partir de res://arte/<fase>/mapa.json.
## A colisão das paredes continua em paredes.gd; aqui ficam desenho, sombras e adereços.

const Z_FORA := -12
const Z_CHAO := -10
const Z_SOMBRA := -7
const Z_SOL := -6
const Z_PAREDE := -5
const Z_DE_PE := 100          # mesma camada do jogador: a ordem é pela base
const PEDACO := 128
const CAMADA_MUNDO := 2
const BALANCO := 0.35

@export_enum("fase1", "fase2") var fase := "fase1"

var dados: Dictionary = {}
var origem := Vector2.ZERO
var oclusores: Array[LightOccluder2D] = []
var tochas: Array[Node] = []
var aderecos: Array[StaticBody2D] = []

var _plantas: Array[Sprite2D] = []
var _balancando: Dictionary = {}
var _agua: Sprite2D
var _tempo := 0.0


func _ready() -> void:
	global_transform = Transform2D.IDENTITY
	y_sort_enabled = true
	dados = JSON.parse_string(FileAccess.get_file_as_string(Arte.PASTA + fase + "/mapa.json"))
	origem = _v(dados["origem"])
	_montar_fundo()
	_montar_abas()
	_montar_oclusores()
	_montar_aderecos()
	_montar_tochas()
	if fase == "fase2":
		_montar_agua_e_sol()
		_montar_plantas()
	_ajustar_grade.call_deferred()


## Sprites postos na cena (pistas, painéis) vão para a grade de arte.
func _ajustar_grade() -> void:
	for no: Node2D in get_tree().get_nodes_in_group("grade"):
		Arte.ajustar(no)
	for no: Sprite2D in get_tree().get_nodes_in_group("de_pe"):
		_ordenar_pela_base(no)


## Objeto em pé posto na cena: passa a ser ordenado pela base, sem mudar de lugar na tela.
func _ordenar_pela_base(no: Sprite2D) -> void:
	var base := no.global_position.y + no.texture.get_height() * Arte.U / 2.0
	var desce := base - Jogador.ORDEM - no.global_position.y
	no.global_position.y += desce
	no.offset.y = -desce / Arte.U
	no.z_index = Z_DE_PE


## Save gravado antes de existirem adereços: tira o jogador e os itens soltos de cima deles.
## Só mexe em quem toca um adereço; as paredes são as mesmas de sempre. Não regrava o save.
func desencalhar(jogador: Jogador, itens: Array[Node] = []) -> void:
	await get_tree().physics_frame
	var colisor: CollisionShape2D = jogador.get_node("CollisionShape2D")
	var desvio := _ponto_livre(colisor.shape, colisor.global_position, [jogador.get_rid()])
	if desvio != Vector2.ZERO:
		jogador.global_position += desvio
		get_viewport().get_camera_2d().reposicionar()
	var circulo := CircleShape2D.new()
	circulo.radius = 40.0
	for item: Pickable in itens:
		if item.slot_atual == null and not item.carregado:
			item.global_position += _ponto_livre(circulo, item.global_position, [item.get_rid()])


## Deslocamento até o ponto livre mais próximo, em anéis; zero se não toca adereço.
func _ponto_livre(forma: Shape2D, onde: Vector2, ignorar: Array[RID]) -> Vector2:
	if not _toca(forma, onde, ignorar, true):
		return Vector2.ZERO
	for raio in range(20, 420, 20):
		var passos := maxi(8, int(TAU * raio / 20.0))
		for i in passos:
			var desvio := Vector2.DOWN.rotated(TAU * i / passos) * raio
			if not _toca(forma, onde + desvio, ignorar, false):
				return desvio
	return Vector2.ZERO


func _toca(forma: Shape2D, onde: Vector2, ignorar: Array[RID], so_adereco: bool) -> bool:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.transform = Transform2D(0.0, onde)
	consulta.collision_mask = CAMADA_MUNDO
	consulta.exclude = ignorar
	var achados := get_world_2d().direct_space_state.intersect_shape(consulta, 16)
	if not so_adereco:
		return not achados.is_empty()
	return achados.any(func(a: Dictionary) -> bool: return (a["collider"] as Node).is_in_group("adereco"))


## Canto e tamanho do mapa em unidades do mundo.
func retangulo() -> Rect2:
	return Rect2(origem, _v(dados["tamanho"]) * Arte.U)


func mundo(arte: Vector2) -> Vector2:
	return origem + arte * Arte.U


func _process(delta: float) -> void:
	_tempo += delta
	if _agua != null:
		_agua.frame = int(_tempo * 3.0) % 4
	if _plantas.is_empty():
		return
	var jogador := get_tree().get_first_node_in_group("player") as Jogador
	if jogador == null:
		return
	var pes := jogador.pos_pes()
	for planta in _plantas:
		var base: Vector2 = planta.get_meta("base")
		var perto := jogador.velocity.length() > 10.0 and base.distance_to(pes) < 70.0
		if perto and not _balancando.has(planta):
			_balancando[planta] = BALANCO
	for planta: Sprite2D in _balancando.keys():
		var resta: float = _balancando[planta] - delta
		var casa: Vector2 = planta.get_meta("casa")
		if resta <= 0.0:
			planta.position = casa
			_balancando.erase(planta)
			continue
		_balancando[planta] = resta
		planta.position = casa + Vector2(Arte.U if sin(resta * 36.0) > 0.0 else -Arte.U, 0.0)


func _canto(x: float, y: float, textura: Texture2D, camada: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = textura
	s.centered = false
	s.z_index = camada
	s.position = mundo(Vector2(x, y))
	s.scale = Vector2(Arte.U, Arte.U)
	add_child(s)
	return s


func _montar_fundo() -> void:
	for borda: Dictionary in dados["externa"]:
		_canto(borda["x"], borda["y"], Arte.tex(fase + "/" + borda["arquivo"]), Z_FORA)
	for camada: Array in [["chao", Z_CHAO], ["parede", Z_PAREDE]]:
		for p: Array in dados[camada[0]]:
			var nome := "%s/%s_%d_%d.png" % [fase, camada[0], int(p[0]), int(p[1])]
			_canto(int(p[0]) * PEDACO, int(p[1]) * PEDACO, Arte.tex(nome), camada[1])


## Nó de pé: a posição y (para a ordem) fica 100 acima da base, como a do jogador.
func _de_pe(textura: Texture2D, base: Vector2, quadros := 1) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = textura
	s.hframes = quadros
	s.z_index = Z_DE_PE
	s.scale = Vector2(Arte.U, Arte.U)
	var tam := textura.get_size() / Vector2(quadros, 1)
	s.centered = false
	s.offset = Vector2(-floorf(tam.x / 2.0), -tam.y + Jogador.ORDEM / Arte.U)
	s.position = base - Vector2(0.0, Jogador.ORDEM)
	return s


func _montar_abas() -> void:
	for aba: Dictionary in dados["abas"]:
		var textura := Arte.tex(fase + "/" + aba["arquivo"])
		var s := Sprite2D.new()
		s.texture = textura
		s.centered = false
		s.z_index = Z_DE_PE
		s.scale = Vector2(Arte.U, Arte.U)
		var base := mundo(Vector2(aba["x"], aba["base"]))
		# Ordenada pela borda norte da parede: quem tem os pés ao norte fica atrás.
		s.position = base - Vector2(0.0, Jogador.ORDEM)
		s.offset = Vector2(0.0, (mundo(Vector2(aba["x"], aba["y"])).y - s.position.y) / Arte.U)
		add_child(s)


func _montar_oclusores() -> void:
	for r: Array in dados["oclusores"]:
		var canto := mundo(Vector2(r[0], r[1]))
		var tam := Vector2(r[2], r[3]) * Arte.U
		var poligono := OccluderPolygon2D.new()
		poligono.polygon = PackedVector2Array([canto, canto + Vector2(tam.x, 0.0), canto + tam, canto + Vector2(0.0, tam.y)])
		var o := LightOccluder2D.new()
		o.occluder = poligono
		add_child(o)
		oclusores.append(o)


func _montar_aderecos() -> void:
	for item: Dictionary in dados["aderecos"]:
		var tipo: String = item["tipo"]
		var base := mundo(Vector2(item["x"], item["base"]))
		var colisao := Vector2(item["colisao"][0], item["colisao"][1]) * Arte.U
		var sombra := Arte.sprite(self, Arte.tex("aderecos/sombra_%s.png" % tipo), base + Vector2(10.0, -10.0), Z_SOMBRA)
		sombra.name = "Sombra"

		var corpo := StaticBody2D.new()
		corpo.collision_layer = CAMADA_MUNDO
		corpo.collision_mask = 0
		corpo.add_to_group("adereco")
		var sprite := _de_pe(Arte.tex("aderecos/%s.png" % tipo), base, 4 if tipo == "braseiro" else 1)
		corpo.position = sprite.position
		sprite.position = Vector2.ZERO
		corpo.scale = Vector2.ONE
		corpo.z_index = Z_DE_PE
		sprite.z_index = 0
		corpo.add_child(sprite)
		var forma := RectangleShape2D.new()
		forma.size = colisao
		var colisor := CollisionShape2D.new()
		colisor.shape = forma
		colisor.position = base - Vector2(0.0, colisao.y / 2.0) - corpo.position
		corpo.add_child(colisor)
		add_child(corpo)
		aderecos.append(corpo)
		if tipo == "braseiro":
			var luz := TochaLuz.new()
			luz.configurar(sprite, base - Vector2(0.0, 22.0 * Arte.U), 0.35)
			add_child(luz)
			tochas.append(luz)


func _montar_tochas() -> void:
	for t: Array in dados["tochas"]:
		var chama := mundo(Vector2(t[0], t[1]))
		var sprite := Arte.sprite(self, Arte.tex("aderecos/tocha.png"), chama, Z_PAREDE + 1, false)
		sprite.hframes = 4
		Arte.ajustar(sprite, chama + Vector2(0.0, 7.0 * Arte.U))
		var luz := TochaLuz.new()
		luz.configurar(sprite, chama, 1.0)
		add_child(luz)
		tochas.append(luz)


func _montar_agua_e_sol() -> void:
	var textura := Arte.tex("fase2/agua.png")
	var canto := _v(dados["agua_canto"])
	_agua = _canto(canto.x, canto.y, textura, Z_CHAO + 1)
	_agua.hframes = 4


func _montar_plantas() -> void:
	for p: Dictionary in dados["plantas"]:
		var tipo: String = p["tipo"]
		var base := mundo(Vector2(p["x"], p["base"]))
		var sprite := _de_pe(Arte.tex("aderecos/%s_%d.png" % [tipo, int(p["variante"])]), base)
		sprite.flip_h = p["espelho"]
		sprite.set_meta("base", base)
		sprite.set_meta("casa", sprite.position)
		add_child(sprite)
		_plantas.append(sprite)
		Arte.sprite(self, Arte.tex("aderecos/sombra_%s.png" % tipo), base + Vector2(10.0, -5.0), Z_SOMBRA)


func _v(valor: Array) -> Vector2:
	return Vector2(float(valor[0]), float(valor[1]))
