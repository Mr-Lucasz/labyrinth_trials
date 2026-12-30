class_name Arte
extends RefCounted
## Regras comuns da arte nova: 1 pixel de arte = 5 unidades do mundo, sem rotação.

const U := 5.0
const PASTA := "res://arte/"

static var _sem_luz: CanvasItemMaterial
static var _guardadas: Dictionary = {}


## Guarda a referência: quem desenha com draw_* não segura a textura sozinho.
static func tex(caminho: String) -> Texture2D:
	if not _guardadas.has(caminho):
		_guardadas[caminho] = load(PASTA + caminho)
	return _guardadas[caminho]


static func na_grade(ponto: Vector2) -> Vector2:
	return (ponto / U).round() * U


## Itens, pistas e puzzles não escurecem com a luz da fase.
static func sem_luz() -> CanvasItemMaterial:
	if _sem_luz == null:
		_sem_luz = CanvasItemMaterial.new()
		_sem_luz.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _sem_luz


## Deixa o nó com escala global (5,5), sem rotação e com o canto na grade,
## mesmo que os pais (cena da fase 2 e puzzles) tenham escalas quebradas.
static func ajustar(no: Node2D, centro: Variant = null) -> void:
	var onde: Vector2 = no.global_position if centro == null else centro
	var meio := Vector2.ZERO
	var sprite := no as Sprite2D
	if sprite != null and sprite.texture != null and sprite.centered:
		var quadro := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
		# Textura de lado ímpar tem o centro no meio de um pixel de arte.
		meio = Vector2(fmod(quadro.x, 2.0), fmod(quadro.y, 2.0)) * U / 2.0
	no.global_transform = Transform2D(0.0, Vector2(U, U), 0.0, na_grade(onde - meio) + meio)


## Sprite novo, já na grade, como filho de "pai".
static func sprite(pai: Node, textura: Texture2D, mundo: Vector2, camada: int, iluminado := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = textura
	s.z_index = camada
	if not iluminado:
		s.material = sem_luz()
	pai.add_child(s)
	ajustar(s, mundo)
	return s
