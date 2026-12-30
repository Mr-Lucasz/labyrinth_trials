extends Node2D
## O que se mexe sobre os fundos do menu e das telas finais: chamas, portal e personagem.
## As posições estão em pixels do fundo (384x216), ampliado 3x.

const ZOOM := 3.0
const TOCHAS: Array[Vector2] = [Vector2(226, 84), Vector2(314, 84)]
const TOCHAS_PAINEL: Array[Vector2] = [Vector2(40, 84), Vector2(344, 84)]
const PES := Vector2(270, 190)
const CANTO_PORTAL := Vector2(240, 60)

@export_enum("menu", "painel", "vitoria", "derrota") var modo := "menu"

var _tochas: Array[Sprite2D] = []
var _portal: Sprite2D
var _heroi: AnimatedSprite2D
var _tempo := 0.0


func _ready() -> void:
	scale = Vector2(ZOOM, ZOOM)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for ponto in TOCHAS:
		var tocha := _sprite(Arte.tex("aderecos/tocha.png"), ponto - Vector2(9, 10))
		tocha.hframes = 4
		_tochas.append(tocha)
	_portal = _sprite(Arte.tex("aderecos/portal_fase1.png"), CANTO_PORTAL)
	_portal.hframes = 4
	_heroi = AnimatedSprite2D.new()
	_heroi.sprite_frames = load("res://arte/personagem_quadros.tres")
	_heroi.centered = false
	_heroi.position = PES - Vector2(16, 56)
	add_child(_heroi)
	mostrar(modo)


## Troca entre as composições das três telas.
func mostrar(qual: String) -> void:
	modo = qual
	_portal.visible = modo == "vitoria"
	_heroi.visible = modo != "painel"
	var pontos := TOCHAS_PAINEL if modo == "painel" else TOCHAS
	for i in _tochas.size():
		_tochas[i].position = pontos[i] - Vector2(9, 10)
	for tocha in _tochas:
		tocha.texture = Arte.tex("aderecos/tocha_apagada.png" if modo == "derrota" else "aderecos/tocha.png")
		tocha.hframes = 1 if modo == "derrota" else 4
	_heroi.modulate = Color(0.55, 0.62, 0.85) if modo == "derrota" else Color.WHITE
	_heroi.play(&"andar_cima" if modo == "menu" else &"parado_baixo")
	_heroi.speed_scale = 0.6 if modo == "menu" else 1.0


func _process(delta: float) -> void:
	_tempo += delta
	if modo != "derrota":
		for i in _tochas.size():
			_tochas[i].frame = int(_tempo * 8.0 + i * 2) % 4
	_portal.frame = int(_tempo * 8.0) % 4


func _sprite(textura: Texture2D, canto: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = textura
	s.centered = false
	s.position = canto
	add_child(s)
	return s
