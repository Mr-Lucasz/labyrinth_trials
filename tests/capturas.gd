extends "res://tests/teste_fluxo.gd"
## Capturas de tela para conferência visual. Rodar como cena, sem --headless.
## As imagens vão para res://tests/saida/.

const SAIDA := "res://tests/saida/"


func _executar() -> void:
	var raiz := get_tree().root
	get_parent().remove_child(self)
	raiz.add_child(self)
	get_tree().current_scene = null
	Global.pasta = "user://teste/"
	Transicao.duracao = 0.0
	load("res://scripts/pausa.gd").pausar_ao_perder_foco = false
	DirAccess.make_dir_recursive_absolute(SAIDA)
	await _preparar()
	Config.musica = 0.0
	Config.efeitos = 0.0
	Config.aplicar()
	await _menu()
	await _fase1()
	await _fase2()
	await _finais()
	print("=== capturas prontas, %d falhas ===" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _foto(nome: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SAIDA + nome + ".png")
	print("foto %s" % nome)


## Leva o jogador a um ponto do mundo e encosta a câmera.
func _olhar(ponto: Vector2) -> void:
	await _pes_em(ponto)
	_cena().camera.reposicionar()
	await _quadros(6)


## Move o jogador e encosta a câmera nele.
func _ir(ponto_px: Vector2) -> void:
	await _pes_em(_px(ponto_px))
	_cena().camera.reposicionar()


func _menu() -> void:
	Global.novo_jogo("lucas")
	Global.salvar()
	Global.novo_jogo("maria eduarda")
	Global.fase_atual = 2
	Global.estado_fase2 = {"formas": true}
	Global.salvar()
	for i in 10:
		Global.add_score("jogador %d" % i, 95.0 + i * 31.0)
	_gravar("ranking.dat", JSON.stringify([{"nickname": "veterano", "time": 61.0}]))
	Global.novo_jogo("")

	var menu := await _abrir(Global.CENA_MENU)
	await _esperar(0.3)
	await _foto("menu")
	for par: Array in [["ButtonNovo", "menu_apelido"], ["ButtonCarregar", "menu_carregar"],
			["ButtonRanking", "menu_ranking"], ["ButtonConfiguracoes", "menu_configuracoes"],
			["ButtonSobre", "menu_sobre"]]:
		await _clicar_botao(menu.get_node("%" + par[0]))
		await _foto(par[1])
		if par[0] == "ButtonNovo":
			menu.get_node("%Apelido").text = "!!!"
			await _clicar_botao(menu.get_node("%Confirmar"))
			await _foto("menu_apelido_erro")
			menu.get_node("%Apelido").text = "lucas"
			await _clicar_botao(menu.get_node("%Confirmar"))
			await _foto("menu_confirmar")
			await _tecla(KEY_ESCAPE)
		await _tecla(KEY_ESCAPE)


func _fase1() -> void:
	Global.novo_jogo("fotos")
	var fase := await _abrir(Global.CENA_FASE1)
	await _esperar(0.5)
	await _foto("f1_inicio")
	await _apertar("mapa")
	await _esperar(1.0)
	await _foto("f1_mapa")
	await _apertar("mapa")
	await _esperar(0.5)

	# Mesmo enquadramento da amostra aprovada.
	await _olhar(Vector2(1722, -1701))
	await _foto("f1_amostra")
	# Ordem em y: atrás e na frente de um adereço e de uma parede.
	var cenario: Cenario = fase.get_node("Cenario")
	var barril: Node2D = cenario.aderecos[2]
	var base: Vector2 = (barril.get_child(1) as CollisionShape2D).global_position
	await _pes_em(base + Vector2(20, -70))
	fase.camera.reposicionar()
	await _foto("f1_y_atras_adereco")
	await _pes_em(base + Vector2(20, 90))
	fase.camera.reposicionar()
	await _foto("f1_y_frente_adereco")
	var i := 0
	var mapa: Vector2 = fase.camera.mapa.texture.get_size()
	i = 0
	for canto: Vector2 in [Vector2(60, 90), Vector2(mapa.x - 60, 90), Vector2(60, mapa.y - 20),
			Vector2(mapa.x - 60, mapa.y - 20)]:
		i += 1
		await _ir(canto)
		await _foto("f1_canto_%d" % i)

	var jogador: Jogador = fase.jogador
	var triangulo: Pickable = fase.get_node("Triangulo")
	await _pes_em(triangulo.global_position)
	fase.camera.reposicionar()
	await _foto("f1_item_destaque")
	await _apertar("interagir")
	await _foto("f1_item_na_mao")
	for par: Array in [["mover_baixo", "baixo"], ["mover_cima", "cima"], ["mover_esquerda", "esquerda"],
			["mover_direita", "direita"]]:
		await _ir(Vector2(1220, 640))
		Input.action_press(par[0])
		await _esperar(0.35)
		await _foto("f1_carregando_%s" % par[1])
		Input.action_release(par[0])
		await _quadros(4)
	await _pes_em(fase.get_node("Slots/Slot_Triangulo").global_position)
	fase.camera.reposicionar()
	await _foto("f1_slot_destaque")
	await _apertar("interagir")
	await _apertar("dica")
	await _foto("f1_slot_cheio_e_dica")
	await _pegar(fase.get_node("Numero1"))
	await _pes_em(fase.get_node("SlotsNumbers/Slot_2").global_position)
	fase.camera.reposicionar()
	await _foto("f1_slots_numeros")
	await _apertar("interagir")
	await _pes_em(fase.get_node("ArrowSlots/Seta2").global_position)
	fase.camera.reposicionar()
	await _foto("f1_setas")

	for texto in ["TextoFormas", "TextoSetas", "TextoNumeros"]:
		var rotulo: Control = fase.find_child(texto)
		jogador.global_position = rotulo.get_global_rect().get_center() + Vector2(0, 250) - Jogador.PES
		await _quadros(4)
		fase.camera.reposicionar()
		await _foto("f1_" + texto.to_snake_case())

	# Personagem encostado por cima e por baixo de uma parede.
	await _ir(Vector2(720, 400))
	await _segurar(["mover_cima"], 1.2)
	fase.camera.reposicionar()
	await _foto("f1_parede_abaixo")
	await _segurar(["mover_baixo"], 1.5)
	fase.camera.reposicionar()
	await _foto("f1_parede_acima")

	await _pes_em(fase.portal.global_position + Vector2(0, -360))
	fase.camera.reposicionar()
	await _foto("f1_portal_inativo")
	for qual in ["formas", "numeros", "setas"]:
		fase.resolver(qual)
	await _esperar(0.6)
	await _foto("f1_portal_ativo")

	Config.definir_efeitos_visuais("reduzidos")
	await _olhar(Vector2(1722, -1701))
	await _foto("f1_reduzido")
	Config.definir_efeitos_visuais("completos")
	await _quadros(4)

	await _apertar("pausar")
	await _foto("pausa")
	await _clicar_botao(fase.pausa.get_node("%AbrirConfiguracoes"))
	await _foto("pausa_configuracoes")
	await _tecla(KEY_ESCAPE)
	await _apertar("pausar")
	get_tree().paused = false


func _fase2() -> void:
	var fase := await _nova_fase2("fotos")
	await _esperar(0.5)
	await _foto("f2_inicio")
	Config.definir_efeitos_visuais("reduzidos")
	await _quadros(4)
	await _foto("f2_inicio_reduzido")
	Config.definir_efeitos_visuais("completos")
	for par: Array in [["f2_amostra", Vector2(330, -1180)], ["f2_pista_vaso", Vector2(285, -1425)],
			["f2_pista_cristal", Vector2(1186, -1190)], ["f2_pista_tapecaria", Vector2(1637, -2092)],
			["f2_lagoa", Vector2(250, -400)]]:
		await _olhar(par[1])
		await _foto(par[0])
	await _apertar("mapa")
	await _esperar(1.0)
	await _foto("f2_mapa")
	await _apertar("mapa")

	var mapa: Vector2 = fase.camera.mapa.texture.get_size()
	var i := 0
	for canto: Vector2 in [Vector2(130, 180), Vector2(mapa.x - 100, 180), Vector2(60, mapa.y - 20),
			Vector2(mapa.x - 60, mapa.y - 20)]:
		i += 1
		await _ir(canto)
		await _foto("f2_canto_%d" % i)

	await _pes_em(fase.portal.global_position + Vector2(0, 40))
	fase.camera.reposicionar()
	await _foto("f2_portal_inativo")
	for qual in ["formas", "cores", "quebra"]:
		await _ir_ao_puzzle(qual)
		fase.camera.reposicionar()
		await _foto("f2_%s_fora" % qual)
		await _apertar("interagir")
		await _esperar(0.9)
		await _foto("f2_%s_modo" % qual)
		if qual == "cores":
			for nome in ["Amarelo", "Vermelho", "Verde"]:
				await _clicar_mundo(_botao_cor(nome))
			await _foto("f2_cores_erro")
			await _esperar(1.4)
			for nome in ["Vermelho", "Amarelo", "Verde"]:
				await _clicar_mundo(_botao_cor(nome))
			await _foto("f2_cores_resolvido")
		elif qual == "formas":
			await _jogar_formas()
			await _foto("f2_formas_resolvido")
		else:
			# Uma peça no lugar certo, para ver o selo do canto.
			var q: Node2D = fase.puzzle_quebra_cabeca
			var antes: int = q.pecas[4].id_peca_atual
			q.pecas[4].id_peca_atual = 4
			q._colorir()
			await _foto("f2_quebra_certa")
			q.pecas[4].id_peca_atual = antes
			q._colorir()
			await _clicar_mundo(q.pecas[0])
			await _foto("f2_quebra_selecionada")
			await _clicar_mundo(fase.puzzle_quebra_cabeca.pecas[0])
			await _jogar_quebra()
			await _foto("f2_quebra_resolvido")
		await _esperar(1.0)

	await _pes_em(fase.portal.global_position + Vector2(0, 170))
	fase.camera.reposicionar()
	await _esperar(0.6)
	await _foto("f2_portal_ativo")

	fase = await _nova_fase2("fotos")
	fase.tempo_restante = 42.0
	await _esperar(0.3)
	await _foto("f2_relogio_vermelho")


func _finais() -> void:
	Global.resultado = {"tipo": "vitoria", "tempo": 187.0, "posicao": 3}
	var tela := await _abrir(Global.CENA_FINAL)
	await _esperar(0.3)
	await _foto("vitoria")
	await _clicar_botao(tela.get_node("%Principal"))
	await _foto("vitoria_ranking")
	Global.resultado = {"tipo": "derrota", "resolvidos": 2}
	await _abrir(Global.CENA_FINAL)
	await _esperar(0.3)
	await _foto("derrota")
