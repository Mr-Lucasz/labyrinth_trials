extends Node
## Testes de ponta a ponta. Rodar como cena (veja o README).
## Argumentos opcionais depois de "--" escolhem os testes: -- T1 T7

const PASTA := "user://teste/"
const LIMITE_SEGUNDOS := 180.0

var oks := 0
var falhas := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_executar.call_deferred()


func _executar() -> void:
	# Sai da cena atual, senão a primeira troca de cena apaga o teste.
	var raiz := get_tree().root
	get_parent().remove_child(self)
	raiz.add_child(self)
	get_tree().current_scene = null
	get_tree().create_timer(LIMITE_SEGUNDOS, true, false, true).timeout.connect(_estourou)
	Global.pasta = PASTA
	Transicao.duracao = 0.0
	_limpar_pasta()
	Config.carregar()

	var escolhidos := OS.get_cmdline_user_args()
	for numero in range(1, 18):
		var nome := "T%d" % numero
		if not escolhidos.is_empty() and not escolhidos.has(nome):
			continue
		if not has_method("_t%d" % numero):
			continue
		print("--- %s" % nome)
		await _preparar()
		await call("_t%d" % numero)

	print("=== %d OK, %d FALHOU ===" % [oks, falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _estourou() -> void:
	print("FALHOU limite de %d s estourado" % int(LIMITE_SEGUNDOS))
	get_tree().quit(1)


func verificar(cond: bool, nome: String) -> void:
	if cond:
		oks += 1
		print("OK     %s" % nome)
	else:
		falhas += 1
		print("FALHOU %s" % nome)


func _limpar_pasta() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var dir := DirAccess.open(PASTA)
	for arquivo in dir.get_files():
		dir.remove(arquivo)


func _preparar() -> void:
	_soltar_entradas()
	get_tree().paused = false
	_limpar_pasta()
	Global.novo_jogo("")


func _soltar_entradas() -> void:
	for acao in ["mover_esquerda", "mover_direita", "mover_cima", "mover_baixo", "correr",
			"interagir", "mapa", "dica", "pausar"]:
		if InputMap.has_action(acao):
			Input.action_release(acao)


func _gravar(nome: String, texto: String) -> void:
	var arquivo := FileAccess.open(PASTA + nome, FileAccess.WRITE)
	arquivo.store_string(texto)
	arquivo.close()


# --- T1 a T4: dados ---

func _t1() -> void:
	var casos := {
		"a/b:c": "abc",
		"../x": "x",
		"   ana   ": "ana",
		"  João Zé  ": "João Zé",
		"abcdefghijklmnopqrstuvwxyz1234567890abcd": "abcdefghijkl",
		"!@#$%¨&*()": "",
		"": "",
		"a_b-c 9": "a_b-c 9",
		"x×y÷z": "xyz",
	}
	for entrada: String in casos:
		var saida: String = Global.limpar_apelido(entrada)
		verificar(saida == casos[entrada], "limpar_apelido(\"%s\") = \"%s\"" % [entrada, saida])
	verificar(Global.formatar_tempo(75.9) == "01:15", "formatar_tempo")


func _t2() -> void:
	Global.novo_jogo("a/b:c")
	Global.fase_atual = 2
	Global.tempo_total = 83.25
	Global.estado_fase1 = {"formas": true, "numeros": true, "setas": true, "jogador": [2319.0, -187.0]}
	Global.estado_fase2 = {"formas": true, "cores": false, "quebra": false, "tempo_restante": 241.5}
	var fase1: Dictionary = Global.estado_fase1.duplicate(true)
	var fase2: Dictionary = Global.estado_fase2.duplicate(true)
	verificar(Global.salvar(), "salva com apelido que tinha caracteres proibidos")
	Global.novo_jogo("outro")
	verificar(Global.carregar_save(Global.caminho_save("a/b:c")), "carrega o save")
	verificar(Global.player_nickname == "abc" and Global.fase_atual == 2, "apelido e fase iguais")
	verificar(is_equal_approx(Global.tempo_total, 83.25), "tempo igual")
	verificar(Global.estado_fase1 == fase1 and Global.estado_fase2 == fase2, "estados das fases iguais")
	_gravar("savegame_quebrado.dat", "{isto não é json")
	_gravar("savegame_lixo.save", "lixo lixo lixo")
	verificar(not Global.carregar_save(PASTA + "savegame_quebrado.dat"), "corrompido não carrega")
	verificar(Global.player_nickname == "abc", "carga falha não mexe na sessão")
	var lista: Array = Global.listar_saves()
	verificar(lista.size() == 1 and lista[0]["apelido"] == "abc", "corrompidos fora da lista")
	verificar(lista.size() == 1 and lista[0]["fase"] == 2 and lista[0]["resolvidos"] == 1, "resumo do save")


func _t3() -> void:
	_gravar("savegame_um.dat", JSON.stringify({
		"nickname": "um", "fase_atual": 1, "shape_completed": true, "number_completed": false,
		"arrow_completed": true, "position": {"x": 1.0, "y": 2.0},
		"start_time": 1000.0, "timestamp": 1200.0,
	}))
	verificar(Global.carregar_save(PASTA + "savegame_um.dat"), "carrega .dat antigo da fase 1")
	verificar(Global.fase_atual == 1 and Global.estado_fase1.get("formas") == true
			and Global.estado_fase1.get("numeros") == false and Global.estado_fase1.get("setas") == true,
			"flags antigos convertidos")
	verificar(is_equal_approx(Global.tempo_total, 200.0), "tempo = timestamp - start_time")
	verificar(not Global.estado_fase1.has("jogador"), "posição antiga ignorada")
	verificar(not FileAccess.file_exists(PASTA + "savegame_um.dat.bak"), "carregar não mexe no disco")
	Global.salvar()
	verificar(FileAccess.file_exists(PASTA + "savegame_um.dat.bak"), "cópia .bak antes de sobrescrever")

	_gravar("savegame_dois.dat", JSON.stringify({
		"nickname": "dois", "fase_atual": 2, "shape_completed": true, "number_completed": true,
		"arrow_completed": true,
	}))
	verificar(Global.carregar_save(PASTA + "savegame_dois.dat"), "carrega .dat antigo da fase 2")
	verificar(Global.fase_atual == 2 and Global.estado_fase2.is_empty() and Global.tempo_total == 0.0,
			"fase 2 sem puzzles e tempo zero")

	var arquivo := FileAccess.open(PASTA + "savegame_tres.save", FileAccess.WRITE)
	arquivo.store_var({"player_name": "tres", "shape_completed": true})
	arquivo.close()
	verificar(Global.existe_save("tres"), "existe_save enxerga .save")
	var nomes: Array = Global.listar_saves().map(func(s: Dictionary) -> String: return s["apelido"])
	verificar(nomes.has("tres"), ".save aparece na lista")
	verificar(Global.carregar_save(PASTA + "savegame_tres.save"), "carrega .save binário")
	verificar(Global.fase_atual == 1 and Global.tempo_total == 0.0
			and Global.estado_fase1.get("formas") == true, ".save migrado")
	Global.salvar()
	verificar(FileAccess.file_exists(PASTA + "savegame_tres.save"), "arquivo antigo continua no disco")


func _t4() -> void:
	var antigo := JSON.stringify([{"nickname": "velho", "time": 10.0}])
	_gravar("ranking.dat", antigo)
	verificar(Global.add_score("b", 200.0) == 1, "primeira posição")
	verificar(Global.add_score("a", 100.0) == 1, "tempo menor passa à frente")
	verificar(Global.add_score("c", 300.0) == 3, "terceira posição")
	verificar(Global.add_score("a", 500.0) == 1, "tempo pior mantém o melhor")
	var ranking: Array = Global.load_ranking()
	verificar(ranking.size() == 3 and ranking[0]["nickname"] == "a" and ranking[0]["time"] == 100.0
			and ranking[1]["nickname"] == "b" and ranking[2]["nickname"] == "c", "ordem e um por apelido")
	verificar(FileAccess.get_file_as_string(PASTA + "ranking.dat") == antigo, "ranking.dat intacto")
	verificar(Global.load_ranking_antigo().size() == 1, "recordes antigos lidos")
	for i in 60:
		Global.add_score("n%d" % i, 1000.0 + i)
	verificar(Global.load_ranking().size() == 50, "no máximo 50 entradas")


# --- Apoio aos testes de jogo ---

func _cena() -> Node:
	return get_tree().current_scene


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


## Espera a cena aparecer (até 5 s) e a física assentar.
func _aguardar_cena(caminho: String) -> bool:
	for i in 300:
		var cena := get_tree().current_scene
		if cena != null and cena.is_node_ready() and cena.scene_file_path == caminho and not Transicao.ocupado:
			await _quadros(4)
			return true
		await get_tree().physics_frame
	return false


func _abrir(caminho: String) -> Node:
	# Sai antes para a mesma cena ser recarregada do zero.
	get_tree().paused = false
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().change_scene_to_file(caminho)
	verificar_silencioso(await _aguardar_cena(caminho), "abriu %s" % caminho)
	return get_tree().current_scene


func verificar_silencioso(cond: bool, nome: String) -> void:
	if not cond:
		verificar(false, nome)


func _apertar(acao: String) -> void:
	Input.action_press(acao)
	await _quadros(2)
	Input.action_release(acao)
	await _quadros(2)


func _segurar(acoes: Array, segundos: float) -> void:
	for acao: String in acoes:
		Input.action_press(acao)
	await _esperar(segundos)
	for acao: String in acoes:
		Input.action_release(acao)
	await _quadros(2)


func _pes_em(ponto: Vector2) -> void:
	var jogador: Jogador = _cena().jogador
	jogador.global_position = ponto - Jogador.PES
	jogador.velocity = Vector2.ZERO
	await _quadros(4)


func _px(ponto: Vector2) -> Vector2:
	var mapa: Sprite2D = _cena().camera.mapa
	return mapa.to_global(ponto - mapa.texture.get_size() / 2.0)


func _bloqueado(ponto: Vector2, raio: float) -> bool:
	var forma := CircleShape2D.new()
	forma.radius = raio
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.transform = Transform2D(0.0, ponto)
	consulta.collision_mask = 2
	return not _cena().get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


## Pega o item: encosta, confere o alvo e aperta interagir.
func _pegar(item: Node2D) -> void:
	await _pes_em(item.global_position)
	var jogador: Jogador = _cena().jogador
	verificar_silencioso(jogador.alvo == item, "alvo é %s" % item.name)
	await _apertar("interagir")
	verificar_silencioso(jogador.carregado == item, "pegou %s" % item.name)


func _colocar(slot: Node2D) -> void:
	await _pes_em(slot.global_position)
	await _apertar("interagir")


# --- T5 e T6: física ---

func _alcance(fase: Node, alvos: Dictionary) -> void:
	var jogador: Jogador = fase.jogador
	var area: Rect2 = fase.camera.retangulo_mapa()
	var inicio := jogador.pos_pes()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(84, 44)
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.collision_mask = 2
	var espaco := jogador.get_world_2d().direct_space_state
	var visitadas := {Vector2i.ZERO: true}
	var fila: Array[Vector2i] = [Vector2i.ZERO]
	var fora := 0
	var indice := 0
	var menores := {}
	while indice < fila.size():
		var celula := fila[indice]
		indice += 1
		var ponto := inicio + Vector2(celula) * 20.0
		for nome: String in alvos:
			var retangulo: Rect2 = alvos[nome]
			var perto := ponto.clamp(retangulo.position, retangulo.end)
			menores[nome] = minf(menores.get(nome, INF), ponto.distance_to(perto))
		if not area.has_point(ponto):
			fora += 1
			continue
		for passo: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var vizinha := celula + passo
			if visitadas.has(vizinha):
				continue
			consulta.transform = Transform2D(0.0, inicio + Vector2(vizinha) * 20.0)
			if not espaco.intersect_shape(consulta, 1).is_empty():
				continue
			visitadas[vizinha] = true
			fila.append(vizinha)
	verificar(fora == 0, "%s: não há fuga do mapa (%d células, %d fora)" % [fase.name, fila.size(), fora])
	for nome: String in alvos:
		verificar(menores[nome] <= 100.0, "%s: %s alcançável (%.0f)" % [fase.name, nome, menores[nome]])


func _ret_ponto(ponto: Vector2) -> Rect2:
	return Rect2(ponto, Vector2.ZERO)


func _ret_colisor(colisor: CollisionShape2D) -> Rect2:
	var tamanho: Vector2 = (colisor.shape as RectangleShape2D).size * colisor.global_scale.abs()
	return Rect2(colisor.global_position - tamanho / 2.0, tamanho)


func _t5() -> void:
	Global.novo_jogo("t5")
	var fase := await _abrir(Global.CENA_FASE1)
	var alvos := {}
	for item: Node2D in fase.itens + fase.slots_forma + fase.slots_numero + fase.setas:
		alvos[String(item.name)] = _ret_ponto(item.global_position)
	alvos["portal"] = _ret_colisor(fase.get_node("Portal/CollisionShape2D"))
	_alcance(fase, alvos)

	Global.novo_jogo("t5")
	Global.fase_atual = 2
	fase = await _abrir(Global.CENA_FASE2)
	alvos = {}
	for area: AreaPuzzle in fase.areas:
		for filho in area.get_children():
			alvos["%s/%s" % [area.name, filho.name]] = _ret_colisor(filho)
	alvos["portal"] = _ret_colisor(fase.get_node("Portal/CollisionShape2D"))
	_alcance(fase, alvos)


func _t6() -> void:
	Global.novo_jogo("t6")
	var fase := await _abrir(Global.CENA_FASE1)
	var jogador: Jogador = fase.jogador
	await _pes_em(_px(Vector2(1300, 640)))
	var maior := 0.0
	Input.action_press("mover_direita")
	Input.action_press("mover_baixo")
	for i in 18:
		await get_tree().physics_frame
		maior = maxf(maior, jogador.velocity.length())
	Input.action_release("mover_direita")
	Input.action_release("mover_baixo")
	verificar(maior <= 421.0 and maior >= 400.0, "diagonal não passa da velocidade (%.0f)" % maior)

	await _pes_em(_px(Vector2(1220, 640)))
	Input.action_press("mover_direita")
	await _esperar(0.28)
	var andando := jogador.velocity.x
	verificar(absf(andando - 420.0) < 2.0, "atinge a velocidade em menos de 0,3 s (%.0f)" % andando)
	Input.action_release("mover_direita")
	await _esperar(0.28)
	verificar(jogador.velocity == Vector2.ZERO, "para em menos de 0,3 s")

	await _pes_em(_px(Vector2(1200, 640)))
	Input.action_press("correr")
	Input.action_press("mover_direita")
	await _esperar(0.3)
	verificar(jogador.velocity.x > andando + 150.0, "correr é mais rápido (%.0f)" % jogador.velocity.x)
	_soltar_entradas()

	await _pes_em(_px(Vector2(1220, 640)))
	await _segurar(["correr", "mover_esquerda"], 2.0)
	var parede := _px(Vector2(1150, 640)).x
	verificar(jogador.pos_pes().x >= parede + 41.0, "não atravessa a parede a 640 por 2 s")


# --- T7 a T9: fase 1 ---

func _t7() -> void:
	Global.novo_jogo("t7")
	var fase := await _abrir(Global.CENA_FASE1)
	var jogador: Jogador = fase.jogador

	await _pegar(fase.get_node("Triangulo"))
	await _pes_em(fase.get_node("Slots/Slot_Quadrado").global_position + Vector2(0, -20))
	await _apertar("interagir")
	verificar(fase.get_node("Slots/Slot_Quadrado").ocupante == null
			and fase.hud.texto_mensagem() == "Essa forma não encaixa aqui.", "forma errada não encaixa e avisa")
	await _pegar(fase.get_node("Triangulo"))
	await _colocar(fase.get_node("Slots/Slot_Triangulo"))
	verificar(fase.get_node("Triangulo").travado, "forma certa fica travada")
	await _pegar(fase.get_node("Bola"))
	await _colocar(fase.get_node("Slots/Slot_Circulo"))
	await _pegar(fase.get_node("Quadrado"))
	await _colocar(fase.get_node("Slots/Slot_Quadrado"))
	verificar(fase.resolvidos["formas"], "formas resolvidas por entrada real")

	var s1: Slot = fase.get_node("SlotsNumbers/Slot_1")
	var s2: Slot = fase.get_node("SlotsNumbers/Slot_2")
	var s3: Slot = fase.get_node("SlotsNumbers/Slot_3")
	await _pegar(fase.get_node("Numero1"))
	await _colocar(s1)
	await _pegar(fase.get_node("Numero2"))
	await _colocar(s2)
	await _pegar(fase.get_node("Numero3"))
	await _colocar(s3)
	verificar(s1.ocupante != null and s2.ocupante != null and s3.ocupante != null,
			"números em qualquer ordem de colocação")
	verificar(not fase.resolvidos["numeros"] and fase.hud.texto_mensagem().begins_with("A ordem"),
			"ordem errada não resolve e avisa")
	await _pegar(fase.get_node("Numero1"))
	verificar(s1.ocupante == null, "tirar o número libera o slot")
	await _pes_em(_px(Vector2(1320, 560)))
	await _apertar("interagir")
	await _pegar(fase.get_node("Numero2"))
	await _colocar(s1)
	await _pegar(fase.get_node("Numero3"))
	await _colocar(s2)
	await _pegar(fase.get_node("Numero1"))
	await _colocar(s3)
	verificar(fase.resolvidos["numeros"], "números resolvidos depois de corrigir")

	var seta1: Seta = fase.get_node("ArrowSlots/Seta1")
	await _pes_em(seta1.global_position)
	verificar(jogador.alvo == seta1, "alvo é a seta")
	for i in 4:
		await _apertar("interagir")
	verificar(seta1.passos == seta1.passos_inicial, "4 giros seguidos sem sair do lugar")
	for nome in ["Seta1", "Seta2", "Seta3"]:
		var seta: Seta = fase.get_node("ArrowSlots/" + nome)
		await _pes_em(seta.global_position)
		for i in 3:
			if not seta.correta():
				await _apertar("interagir")
		verificar(seta.correta(), "%s na posição certa" % nome)
	verificar(fase.resolvidos["setas"] and fase.esta_completa(), "fase 1 completa")
	verificar(fase.portal.ativo and _cena() == fase, "portal ativo e a fase continua")


func _t8() -> void:
	Global.novo_jogo("t8")
	var fase := await _abrir(Global.CENA_FASE1)
	var jogador: Jogador = fase.jogador
	var bola: Pickable = fase.get_node("Bola")
	await _pegar(bola)
	# [ponto na parede em px, direção até a parede]
	var paredes := [
		[Vector2(720, 165), "mover_cima"], [Vector2(57, 800), "mover_esquerda"],
		[Vector2(1483, 250), "mover_direita"], [Vector2(300, 858), "mover_baixo"],
		[Vector2(980, 440), "mover_baixo"], [Vector2(540, 405), "mover_cima"],
		[Vector2(808, 200), "mover_direita"], [Vector2(1300, 516), "mover_cima"],
	]
	var direcoes := {"mover_cima": Vector2.UP, "mover_baixo": Vector2.DOWN,
			"mover_esquerda": Vector2.LEFT, "mover_direita": Vector2.RIGHT}
	for i in paredes.size():
		var acao: String = paredes[i][1]
		var direcao: Vector2 = direcoes[acao]
		var recuo := 60.0 if direcao.x != 0.0 else 40.0
		await _pes_em(_px(paredes[i][0]) - direcao * recuo)
		await _segurar([acao], 0.3)
		await _apertar("interagir")
		await _quadros(3)
		verificar(jogador.carregado == null and not _bloqueado(bola.global_position, 39.0),
				"parede %d: item solto fora da parede" % (i + 1))
		await _apertar("interagir")
		verificar(jogador.carregado == bola, "parede %d: dá para pegar de novo" % (i + 1))


func _t9() -> void:
	Global.novo_jogo("t9")
	var fase := await _abrir(Global.CENA_FASE1)
	await _pes_em(fase.portal.global_position)
	await _esperar(0.3)
	verificar(_cena() == fase and not fase.portal.ativo, "portal inativo não troca de cena")
	await _pes_em(_px(Vector2(1322, 960)))
	for qual in ["formas", "numeros", "setas"]:
		fase.resolver(qual)
	verificar(_cena() == fase, "resolver tudo não troca de cena sozinho")
	Input.action_press("mover_cima")
	# Solta assim que a fase 1 sai, para a tecla não mover o jogador na fase 2.
	for i in 120:
		if _cena() != fase:
			break
		await get_tree().physics_frame
	Input.action_release("mover_cima")
	var chegou := await _aguardar_cena(Global.CENA_FASE2)
	verificar(chegou, "portal ativo leva à fase 2")
	if not chegou:
		return
	await _quadros(10)
	var segunda := _cena()
	var inicio: Vector2 = segunda.to_global(segunda.INICIO)
	verificar(segunda.jogador.global_position.distance_to(inicio) < 5.0,
			"jogador no início da fase 2 (%.1f)" % segunda.jogador.global_position.distance_to(inicio))
	verificar(Global.fase_atual == 2, "save passa para a fase 2")


# --- Entrada de mouse e teclado ---

func _clicar_tela(posicao: Vector2) -> void:
	for apertado: bool in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = apertado
		evento.position = posicao
		evento.global_position = posicao
		get_viewport().push_input(evento, true)
		await _quadros(3)


## Clique num objeto do mundo, pela câmera atual.
func _clicar_mundo(no: Node2D) -> void:
	var ponto := no.global_position
	var colisor := no.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if colisor != null:
		ponto = colisor.global_position
	await _clicar_tela(get_viewport().get_canvas_transform() * ponto)


func _clicar_botao(botao: Control) -> void:
	await get_tree().process_frame
	await _clicar_tela(botao.get_global_rect().get_center())


func _tecla(codigo: Key) -> void:
	for apertado: bool in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = codigo
		evento.physical_keycode = codigo
		evento.pressed = apertado
		get_viewport().push_input(evento, true)
		await _quadros(2)


## Abre o menu e carrega o primeiro save da lista, por cliques.
func _carregar_pelo_menu(cena_esperada: String) -> bool:
	var menu := await _abrir(Global.CENA_MENU)
	var carregar: Button = menu.get_node("%ButtonCarregar")
	if carregar.disabled:
		return false
	await _clicar_botao(carregar)
	await _clicar_botao(menu.get_node("%AbrirSave"))
	return await _aguardar_cena(cena_esperada)


# --- T10 a T12: fase 2 ---

func _area(qual: String) -> AreaPuzzle:
	var nomes := {"formas": "ActivationArea", "cores": "ActivationAreaCores", "quebra": "ActivationAreaQuebraCabeca"}
	return _cena().get_node(nomes[qual])


func _ir_ao_puzzle(qual: String) -> void:
	var colisor: CollisionShape2D = _area(qual).get_node("CollisionShape2D")
	await _pes_em(colisor.global_position)


func _entrar(qual: String) -> void:
	await _ir_ao_puzzle(qual)
	await _apertar("interagir")
	verificar(_cena().em_puzzle == _area(qual), "modo puzzle: %s" % qual)
	await _esperar(0.9)


func _jogar_formas() -> void:
	for slot in _cena().puzzle_formas.slots:
		var peca: Area2D = slot.peca_interativa
		for i in 2:
			if peca.forma_atual != slot.forma_correta:
				await _clicar_mundo(peca)


func _jogar_quebra() -> void:
	var puzzle: Node2D = _cena().puzzle_quebra_cabeca
	for i in 9:
		if puzzle.pecas[i].id_peca_atual == i:
			continue
		for j in range(i + 1, 9):
			if puzzle.pecas[j].id_peca_atual == i:
				await _clicar_mundo(puzzle.pecas[i])
				await _clicar_mundo(puzzle.pecas[j])
				break


func _botao_cor(nome: String) -> Area2D:
	return _cena().puzzle_cores.get_node("BotoesContainer/Botao" + nome)


func _nova_fase2(apelido: String) -> Node:
	Global.novo_jogo(apelido)
	Global.fase_atual = 2
	return await _abrir(Global.CENA_FASE2)


func _t10() -> void:
	var fase := await _nova_fase2("t10")
	var formas: Node2D = fase.puzzle_formas
	var peca: Area2D = formas.slots[0].peca_interativa

	await _ir_ao_puzzle("formas")
	await _esperar(0.9)
	var antes: int = peca.forma_atual
	await _clicar_mundo(peca)
	verificar(peca.forma_atual == antes, "clique fora do modo puzzle não faz nada (formas)")
	await _apertar("interagir")
	verificar(fase.em_puzzle != null and fase.jogador.travado, "E entra no modo puzzle")
	await _apertar("pausar")
	verificar(fase.em_puzzle == null and not get_tree().paused, "Esc sai do puzzle sem pausar")
	await _apertar("interagir")
	await _apertar("interagir")
	verificar(fase.em_puzzle == null and not fase.jogador.travado, "E também sai do puzzle")
	await _entrar("formas")
	await _jogar_formas()
	verificar(fase.resolvidos["formas"], "formas resolvidas por clique")
	await _esperar(1.0)
	verificar(fase.em_puzzle == null, "sai sozinho após resolver")

	var cores: Node2D = fase.puzzle_cores
	await _ir_ao_puzzle("cores")
	await _esperar(0.9)
	await _clicar_mundo(_botao_cor("Vermelho"))
	verificar(cores.sequencia_atual.is_empty(), "clique fora do modo puzzle não faz nada (cores)")
	await _entrar("cores")
	await _clicar_mundo(_botao_cor("Amarelo"))
	var pino: Sprite2D = cores.get_node("PinosContainer/PinoAmarelo")
	verificar(pino.visible and pino.position.x == -270.0, "pino vai para o furo da ordem")
	await _clicar_mundo(_botao_cor("Vermelho"))
	await _clicar_mundo(_botao_cor("Verde"))
	verificar(cores.aguardando and not fase.resolvidos["cores"], "ordem errada marca erro")
	await _clicar_mundo(_botao_cor("Vermelho"))
	verificar(cores.sequencia_atual.size() == 3, "apertos ignorados durante o erro")
	await _esperar(1.4)
	verificar(cores.sequencia_atual.is_empty() and not cores.aguardando, "erro limpa depois da espera")
	# Errar, sair e tentar de novo: a espera antiga não pode apagar a tentativa nova.
	await _tecla(KEY_2)
	await _tecla(KEY_1)
	await _tecla(KEY_3)
	await _apertar("interagir")
	await _apertar("interagir")
	await _esperar(0.6)
	await _tecla(KEY_1)
	await _esperar(0.9)
	verificar(cores.sequencia_atual == ["vermelho"], "tentativa nova não é apagada")
	await _tecla(KEY_2)
	await _clicar_mundo(_botao_cor("Verde"))
	verificar(fase.resolvidos["cores"], "cores resolvidas")
	await _esperar(1.0)

	var quebra: Node2D = fase.puzzle_quebra_cabeca
	await _ir_ao_puzzle("quebra")
	await _esperar(0.9)
	await _clicar_mundo(quebra.pecas[0])
	verificar(quebra.selecionada == -1, "clique fora do modo puzzle não faz nada (quebra-cabeça)")
	await _entrar("quebra")
	var ids: Array = range(9).map(func(i: int) -> int: return quebra.pecas[i].id_peca_atual)
	var permutacao := ids.duplicate()
	permutacao.sort()
	verificar(permutacao == range(9) and range(9).all(func(i: int) -> bool: return ids[i] != i),
			"peças são uma permutação sem nenhuma no lugar")
	await _clicar_mundo(quebra.pecas[0])
	verificar(quebra.selecionada == 0, "primeiro clique marca")
	await _clicar_mundo(quebra.pecas[0])
	verificar(quebra.selecionada == -1, "segundo na mesma desmarca")
	await _clicar_mundo(quebra.pecas[0])
	await _clicar_mundo(quebra.pecas[1])
	verificar(quebra.pecas[0].id_peca_atual == ids[1] and quebra.pecas[1].id_peca_atual == ids[0],
			"dois cliques trocam as peças")
	await _jogar_quebra()
	verificar(fase.resolvidos["quebra"] and fase.esta_completa(), "quebra-cabeça resolvido")
	verificar(fase.portal.ativo, "portal da fase 2 ativo")
	var relogio: float = fase.tempo_restante
	await _esperar(0.5)
	verificar(fase.tempo_restante == relogio, "relógio para no terceiro puzzle")


func _t11() -> void:
	var fase := await _nova_fase2("t11")
	for qual in ["formas", "cores", "quebra"]:
		await _entrar(qual)
		if qual == "formas":
			await _jogar_formas()
		elif qual == "cores":
			for nome in ["Vermelho", "Amarelo", "Verde"]:
				await _clicar_mundo(_botao_cor(nome))
		else:
			await _jogar_quebra()
		await _esperar(1.0)
	verificar(_cena() == fase and Global.resultado.is_empty() and Global.load_ranking().is_empty(),
			"sem vitória antes do portal")
	Global.tempo_total = 125.0
	await _pes_em(fase.portal.global_position)
	verificar(await _aguardar_cena(Global.CENA_FINAL), "portal leva à tela final")
	verificar(Global.resultado.get("tipo") == "vitoria" and Global.resultado.get("posicao") == 1,
			"vitória com posição")
	verificar(_cena().get_node("%Info").text.contains("02:0"), "tela mostra o tempo")
	var ranking: Array = Global.load_ranking()
	verificar(ranking.size() == 1 and ranking[0]["nickname"] == "t11", "uma entrada no ranking")
	verificar(Global.listar_saves().is_empty(), "jogo concluído sai da lista de carregar")


func _t12() -> void:
	var fase := await _nova_fase2("t12")
	fase.resolver("cores")
	fase.tempo_restante = 0.05
	verificar(await _aguardar_cena(Global.CENA_FINAL), "tempo esgotado leva à tela final")
	verificar(Global.resultado.get("tipo") == "derrota" and Global.resultado.get("resolvidos") == 1,
			"derrota com puzzles resolvidos")
	await _clicar_botao(_cena().get_node("%Principal"))
	verificar(await _aguardar_cena(Global.CENA_FASE2), "tentar de novo volta à fase 2")
	fase = _cena()
	verificar(fase.resolvidos["cores"] and not fase.resolvidos["formas"], "mantém os resolvidos")
	verificar(fase.tempo_restante <= 120.0 and fase.tempo_restante > 118.0,
			"dá 120 s (%.1f)" % fase.tempo_restante)


# --- T13 a T15: saves, pausa e menu ---

func _conferir_fase1(feitos: Array, nome: String) -> void:
	var fase := _cena()
	var certo := true
	for qual in ["formas", "numeros", "setas"]:
		certo = certo and fase.resolvidos[qual] == feitos.has(qual)
	for slot: Slot in fase.slots_forma:
		if feitos.has("formas"):
			certo = certo and slot.correto() and slot.ocupante.travado \
					and slot.ocupante.global_position.distance_to(slot.global_position) < 1.0
		else:
			certo = certo and slot.ocupante == null
	if feitos.has("numeros"):
		for slot: Slot in fase.slots_numero:
			certo = certo and slot.correto() and slot.ocupante.travado
	for seta: Seta in fase.setas:
		certo = certo and seta.correta() == feitos.has("setas")
	certo = certo and fase.portal.ativo == (feitos.size() == 3)
	verificar(certo, nome)


func _conferir_fase2(feitos: Array, nome: String) -> void:
	var fase := _cena()
	var certo := true
	var puzzles := {"formas": fase.puzzle_formas, "cores": fase.puzzle_cores, "quebra": fase.puzzle_quebra_cabeca}
	for qual: String in puzzles:
		certo = certo and fase.resolvidos[qual] == feitos.has(qual) and puzzles[qual].resolvido == feitos.has(qual)
	certo = certo and fase.portal.ativo == (feitos.size() == 3)
	verificar(certo, nome)


func _t13() -> void:
	var fases := [
		[Global.CENA_FASE1, 1, ["formas", "numeros", "setas"]],
		[Global.CENA_FASE2, 2, ["formas", "cores", "quebra"]],
	]
	for dados: Array in fases:
		var cena: String = dados[0]
		var q: Array = dados[2]
		for ordem: Array in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]:
			for quantos in [1, 2, 3]:
				_limpar_pasta()
				Global.novo_jogo("t13")
				Global.fase_atual = dados[1]
				var fase := await _abrir(cena)
				var feitos: Array = []
				for i in quantos:
					feitos.append(q[ordem[i]])
					fase.resolver(q[ordem[i]])
				var rotulo := "fase %d %s" % [dados[1], "+".join(feitos)]
				Global.novo_jogo("")
				if not await _carregar_pelo_menu(cena):
					verificar(false, "carregar " + rotulo)
					continue
				if dados[1] == 1:
					_conferir_fase1(feitos, "carrega " + rotulo)
				else:
					_conferir_fase2(feitos, "carrega " + rotulo)
				# Termina a partir do que foi carregado.
				fase = _cena()
				for i in range(quantos, 3):
					fase.resolver(q[ordem[i]])
				await _quadros(2)
				await _pes_em(fase.portal.global_position)
				var destino := Global.CENA_FASE2 if dados[1] == 1 else Global.CENA_FINAL
				verificar(await _aguardar_cena(destino), "dá para terminar " + rotulo)

	# Progresso parcial: peças fora de ordem nos slots e seta girada.
	_limpar_pasta()
	Global.novo_jogo("parcial")
	var primeira := await _abrir(Global.CENA_FASE1)
	primeira.get_node("SlotsNumbers/Slot_1").encaixar(primeira.get_node("Numero1"))
	primeira.get_node("ArrowSlots/Seta2").definir_passos(2)
	primeira.get_node("Bola").global_position = _px(Vector2(720, 400))
	primeira.salvar_progresso()
	var bola: Vector2 = primeira.get_node("Bola").global_position
	verificar(await _carregar_pelo_menu(Global.CENA_FASE1), "carrega o progresso parcial")
	var fase1 := _cena()
	verificar(fase1.get_node("SlotsNumbers/Slot_1").ocupante == fase1.get_node("Numero1"),
			"número continua no slot")
	verificar(fase1.get_node("ArrowSlots/Seta2").passos == 2, "seta continua girada")
	verificar(fase1.get_node("Bola").global_position.distance_to(bola) < 1.0, "item onde foi deixado")


func _t14() -> void:
	var fase := await _nova_fase2("t14")
	await _esperar(0.3)
	await _apertar("pausar")
	verificar(get_tree().paused and fase.pausa.aberta, "Esc pausa")
	var total := Global.tempo_total
	var restante: float = fase.tempo_restante
	await _esperar(0.5)
	verificar(Global.tempo_total == total and fase.tempo_restante == restante, "pausa congela os tempos")
	await _apertar("pausar")
	verificar(not get_tree().paused, "Esc continua")

	Global.novo_jogo("t14b")
	fase = await _abrir(Global.CENA_FASE1)
	var triangulo: Pickable = fase.get_node("Triangulo")
	await _pegar(triangulo)
	await _pes_em(_px(Vector2(720, 400)))
	await _apertar("pausar")
	await _clicar_botao(fase.pausa.get_node("%SalvarSair"))
	verificar(await _aguardar_cena(Global.CENA_MENU) and not get_tree().paused, "salvar e sair vai ao menu")
	Global.novo_jogo("")
	verificar(await _carregar_pelo_menu(Global.CENA_FASE1), "recarrega")
	fase = _cena()
	triangulo = fase.get_node("Triangulo")
	await _quadros(4)
	verificar(not triangulo.carregado and not _bloqueado(triangulo.global_position, 39.0),
			"item que estava na mão fica no chão")
	await _pegar(triangulo)
	verificar(fase.jogador.carregado == triangulo, "item acessível")


func _t15() -> void:
	Global.novo_jogo("dois")
	Global.fase_atual = 2
	Global.estado_fase2 = {"formas": true}
	Global.salvar()
	Global.novo_jogo("")
	var menu := await _abrir(Global.CENA_MENU)
	var carregar: Button = menu.get_node("%ButtonCarregar")
	verificar(not carregar.disabled, "Carregar habilitado com apelido vazio e save em disco")
	await _clicar_botao(carregar)
	var lista: ItemList = menu.get_node("%ListaSaves")
	verificar(lista.item_count == 1 and lista.get_item_text(0) == "dois — Fase 2 — 1/3", "linha do save")
	await _clicar_botao(menu.get_node("%AbrirSave"))
	verificar(await _aguardar_cena(Global.CENA_FASE2) and Global.player_nickname == "dois", "abre a fase certa")

	menu = await _abrir(Global.CENA_MENU)
	await _clicar_botao(menu.get_node("%ButtonNovo"))
	var apelido: LineEdit = menu.get_node("%Apelido")
	apelido.text = "!!!"
	await _clicar_botao(menu.get_node("%Confirmar"))
	verificar(not menu.get_node("%Erro").text.is_empty(), "apelido inválido mostra erro")
	apelido.text = "dois"
	await _clicar_botao(menu.get_node("%Confirmar"))
	verificar(menu.get_node("%PainelConfirmar").visible, "pede confirmação sobre save existente")
	await _tecla(KEY_ESCAPE)
	verificar(menu.get_node("%PainelNovo").visible, "Esc volta ao apelido")
	await _tecla(KEY_ESCAPE)
	verificar(menu.get_node("%Principal").visible, "Esc fecha o painel")

	await _clicar_botao(menu.get_node("%ButtonConfiguracoes"))
	menu.get_node("%Configuracoes").get_node("%Musica").value = 0.25
	Config.musica = 1.0
	Config.carregar()
	verificar(is_equal_approx(Config.musica, 0.25), "volume persiste")

	await _tecla(KEY_ESCAPE)
	await _clicar_botao(menu.get_node("%ButtonNovo"))
	menu.get_node("%Apelido").text = "novato"
	menu.get_node("%Apelido").grab_focus()
	await _tecla(KEY_ENTER)
	verificar(await _aguardar_cena(Global.CENA_FASE1) and Global.player_nickname == "novato", "Enter começa o jogo")


# --- T16: dica, visão de mapa e checkpoint ---

func _t16() -> void:
	Global.novo_jogo("t16")
	var fase := await _abrir(Global.CENA_FASE1)
	var antes := Global.tempo_total
	await _apertar("dica")
	verificar(Global.tempo_total - antes >= 15.0 and fase.hud.texto_mensagem().ends_with("(+15 s)"),
			"dica custa 15 s")
	antes = Global.tempo_total
	await _apertar("dica")
	verificar(Global.tempo_total - antes < 1.0, "dica repetida não custa de novo")

	await _apertar("mapa")
	await _esperar(0.4)
	verificar(fase.camera.visao_geral and fase.camera.zoom.x < 0.6 and fase.jogador.travado,
			"Tab mostra o mapa e trava o jogador")
	await _apertar("mapa")
	await _esperar(0.4)
	verificar(not fase.camera.visao_geral and not fase.jogador.travado
			and is_equal_approx(fase.camera.zoom.x, fase.camera.ZOOM_JOGO), "Tab volta ao jogo")

	fase.resolver("setas")
	await _pes_em(_px(Vector2(720, 400)))
	var gasto := Global.tempo_total
	await _apertar("pausar")
	await _clicar_botao(fase.pausa.get_node("%Checkpoint"))
	verificar(await _aguardar_cena(Global.CENA_FASE1) and _cena() != fase and not get_tree().paused,
			"checkpoint recarrega a fase")
	fase = _cena()
	verificar(fase.resolvidos["setas"] and not fase.resolvidos["formas"], "checkpoint mantém o resolvido")
	verificar(Global.tempo_total >= gasto, "checkpoint não devolve tempo")

# --- T17: arte ---

func _visuais_fora_da_grade(raiz: Node, errados: Array[String], ignorar: Node) -> void:
	for no in raiz.get_children():
		# O HUD, a pausa e a vinheta são de tela, não do mundo.
		if no is CanvasLayer or no == ignorar:
			continue
		if (no is Sprite2D or no is AnimatedSprite2D) and no.is_visible_in_tree():
			var s := no as Node2D
			if not s.global_scale.is_equal_approx(Vector2(5, 5)) or not is_zero_approx(s.global_rotation):
				errados.append("%s %s" % [no.get_path(), s.global_scale])
		_visuais_fora_da_grade(no, errados, ignorar)


func _diferenca_de_pecas(a: Image, b: Image) -> float:
	var diferentes := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if Vector3(p.r - q.r, p.g - q.g, p.b - q.b).length() * 255.0 > 40.0:
				diferentes += 1
	return float(diferentes) / (a.get_width() * a.get_height())


func _t17() -> void:
	for dados_fase: Array in [[Global.CENA_FASE1, "fase1"], [Global.CENA_FASE2, "fase2"]]:
		var nome: String = dados_fase[1]
		Global.novo_jogo("t17")
		Global.fase_atual = 1 if nome == "fase1" else 2
		var fase := await _abrir(dados_fase[0])
		var cenario: Cenario = fase.get_node("Cenario")
		await _quadros(4)

		var errados: Array[String] = []
		_visuais_fora_da_grade(fase, errados, fase.camera.mapa)
		if not errados.is_empty():
			print("       fora da grade: %s" % ", ".join(errados))
		verificar(errados.is_empty(), "%s: todo sprite do mundo em escala 5 e sem rotação" % nome)

		var faces: Array = cenario.dados["faces"]
		var soltas: Array = cenario.dados["tochas"].filter(func(t: Array) -> bool:
			return not faces.any(func(r: Array) -> bool:
				return Rect2(r[0], r[1], r[2], r[3]).has_point(Vector2(t[0], t[1]))))
		verificar(soltas.is_empty(), "%s: toda tocha está sobre uma face de parede" % nome)

		var paredes: Array = fase.find_children("*", "StaticBody2D", true, false).filter(
				func(n: Node) -> bool: return n.get_script() != null and n.get_script().resource_path.ends_with("paredes.gd"))
		var sobre_parede := 0
		var longe := true
		var colunas := 0
		for corpo in cenario.aderecos:
			var colisor: CollisionShape2D = corpo.get_child(1)
			var caixa := _ret_colisor(colisor)
			for parede: Node in paredes:
				for forma: CollisionShape2D in parede.find_children("*", "CollisionShape2D", true, false):
					if _ret_colisor(forma).intersects(caixa):
						sobre_parede += 1
			for alvo: Node2D in get_tree().get_nodes_in_group("pickable") + fase.find_children("*", "Slot", true, false) \
					+ fase.find_children("*", "Seta", true, false) + [fase.portal]:
				if fase.is_ancestor_of(alvo) and caixa.get_center().distance_to(alvo.global_position) < 100.0:
					longe = false
			if (corpo.get_child(0) as Sprite2D).texture.resource_path.ends_with("coluna.png"):
				colunas += 1
		verificar(not paredes.is_empty() and sobre_parede == 0, "%s: nenhum adereço entra em parede" % nome)
		verificar(longe, "%s: adereços a 100 ou mais de item, slot, seta e portal" % nome)
		verificar(colunas <= 3, "%s: no máximo 3 colunas quebradas" % nome)

		Config.definir_efeitos_visuais("reduzidos")
		await _quadros(2)
		var sombras := get_tree().get_nodes_in_group("luz_com_sombra").filter(
				func(l: PointLight2D) -> bool: return l.shadow_enabled)
		var particulas := fase.find_children("*", "CPUParticles2D", true, false).filter(
				func(p: CPUParticles2D) -> bool: return p.emitting)
		verificar(sombras.is_empty() and particulas.is_empty(), "%s: reduzidos desliga sombras e partículas" % nome)
		Config.definir_efeitos_visuais("completos")
		await _quadros(2)
		verificar(get_tree().get_nodes_in_group("luz_com_sombra").all(
				func(l: PointLight2D) -> bool: return l.shadow_enabled)
				and fase.get_node("Atmosfera").find_children("*", "CPUParticles2D", true, false).all(
				func(p: CPUParticles2D) -> bool: return p.emitting), "%s: completos religa na hora" % nome)

	# As nove peças do quebra-cabeça diferem duas a duas.
	var folha := (load("res://arte/puzzles/pecas.png") as Texture2D).get_image()
	var lado := folha.get_height() / 3
	var pecas: Array[Image] = []
	for i in 9:
		pecas.append(folha.get_region(Rect2i(i % 3 * lado, i / 3 * lado, lado, lado)))
	var menor := 1.0
	for i in 9:
		for j in range(i + 1, 9):
			menor = minf(menor, _diferenca_de_pecas(pecas[i], pecas[j]))
	verificar(menor >= 0.45, "as 9 peças diferem em 45%% ou mais dos pixels (menor: %.0f%%)" % (menor * 100.0))

	# Save antigo com jogador e item onde agora há um adereço.
	Global.novo_jogo("t17")
	var fase1 := await _abrir(Global.CENA_FASE1)
	var cenario1: Cenario = fase1.get_node("Cenario")
	var colisor_barril: CollisionShape2D = cenario1.aderecos[1].get_child(1)
	var no_barril := colisor_barril.global_position
	var estado: Dictionary = fase1.coletar_estado()
	estado["jogador"] = [no_barril.x, no_barril.y - Jogador.PES.y]
	estado["itens"]["Bola"] = [no_barril.x, no_barril.y]
	Global.estado_fase1 = estado
	fase1 = await _abrir(Global.CENA_FASE1)
	await _quadros(6)
	var jogador: Jogador = fase1.jogador
	var bola: Pickable = fase1.get_node("Bola")
	var colisor_pes: CollisionShape2D = jogador.get_node("CollisionShape2D")
	var caixa_barril := _ret_colisor((fase1.get_node("Cenario") as Cenario).aderecos[1].get_child(1))
	verificar(not _ret_colisor(colisor_pes).intersects(caixa_barril)
			and jogador.pos_pes().distance_to(no_barril) <= 400.0, "save sobre adereço: jogador recarrega livre")
	verificar(not _bloqueado(bola.global_position, 39.0)
			and bola.global_position.distance_to(no_barril) <= 400.0, "save sobre adereço: item recarrega livre")
	var antes := jogador.pos_pes()
	await _segurar(["mover_baixo"], 0.15)
	await _segurar(["mover_cima"], 0.15)
	await _segurar(["mover_esquerda"], 0.15)
	verificar(jogador.pos_pes().distance_to(antes) > 1.0, "save sobre adereço: o jogador consegue andar")
