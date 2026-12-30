# PLANO — finalizar o Labyrinth Trials

Documento para quem vai implementar. Tudo aqui já foi decidido; se algo não funcionar na prática, faça a menor adaptação possível e registre no fim deste arquivo, em "Desvios".

Itens marcados **[executado]** foram reproduzidos rodando uma cópia do projeto no Godot 4.8. Os demais foram confirmados por leitura do código.

## 0. Regras de trabalho

- **Compatibilidade: Godot 4.4.** Não use API criada depois da 4.4. `config/features` continua com `"4.4"`. O executável disponível é o 4.8, então a compatibilidade com o 4.4 não pode ser testada aqui: diga isso no relatório.
- **Nunca abra a pasta original com o 4.8** (ele regrava `.import`, `project.godot` e cenas). Edite na pasta original e copie para testar (seção 6.1).
- Edite `.tscn`, `.tres` e `project.godot` como texto. Em nós e recursos novos, use só `path=`, sem inventar `uid=`. Preserve os `uid` existentes.
- **Não mude `config/name="labyrinth_trials"`**: ele define a pasta `user://`, e mudar faria os saves antigos sumirem.
- Não baixe nada. Sons novos são gerados por código.
- Textos em português do Brasil, com acentos. GDScript com tabulação e tipos explícitos nas funções públicas.
- Nada de `print` de depuração. Use `push_warning`/`push_error` só para falha real.
- Commits só se quem coordena pedir.

### Conversão de coordenadas usada no plano

As duas imagens de mapa têm 1536×1024. "px" significa pixel da imagem.

| Fase | px → mundo | Tamanho no mundo |
|---|---|---|
| 1 | `x = 1837 + (px-768)*2.37662`, `y = -1144 + (py-512)*2.24` | 3650×2294, canto em (11.8, -2290.9) |
| 2 | local de `Level2`: `(px+11, py-1037)`; mundo: `sprite.to_global(Vector2(px-768, py-512))` | 3216×2158 |

Em código, use sempre `sprite.to_global(Vector2(px, py) - Vector2(768, 512))`.

## 1. Diagnóstico

### 1.1 Bugs que impedem terminar o jogo

| # | Onde | Causa e efeito | Correção |
|---|---|---|---|
| B1 | `scenes/jogador.tscn` (raiz sem grupo), `Level_2.tscn` nó `puzzle_forma_sequencia` com `groups=["player"]`, `activation_area.gd:18` | **[executado]** O jogador não está em `player`; quem está é o puzzle. O jogador entra nas três áreas e os puzzles continuam com `input_pickable=false`. **A fase 2 não pode ser resolvida.** | Grupo `player` na raiz de `jogador.tscn`; remover do puzzle; nova interação (2.3 e 3.2) |
| B2 | `level_2.gd:102-106` | **[executado]** Com 3 puzzles resolvidos só imprime texto. Não há final. | Portal da fase 2 e tela de vitória |
| B3 | `main_menu.gd:138-143`, `Level1Manager.gd:65-77` | **[executado]** Carregar digitando o apelido não aplica os dados em `Global`: o jogador volta com 2 puzzles prontos e o manager com contagem 0. Terminar o terceiro dá contagem 1 e **o jogo trava na fase 1**. | Um único caminho: `Global.carregar_save(arquivo)` |
| B4 | `Level1Manager.gd:6-11` | **[executado]** `_process` troca de cena no quadro seguinte ao terceiro puzzle. O diálogo aberto em `complete_phase()` (217) some e o portal nunca é usado. Também imprime todo quadro. | Remover `_process`; troca só pelo portal |
| B5 | `area_2d_(portal_saída).gd:6,16` | `ativar_portal()` só é chamado no `_ready` do portal, e `../Level1` não existe (o portal é filho de `Level1`). **[executado]** `portal_ativo` fica sempre falso. | `portal.gd` novo, ativado pelo manager |
| B6 | `level_2.gd:36-42` | **[executado]** A posição do checkpoint da fase 1 é aplicada como posição local na fase 2: o jogador nasceu em (622, -3346), fora do mapa. | Save separado por fase |
| B7 | `main_menu.gd:56,143` | Carregar abre sempre `Level1.tscn`. | Abrir a cena de `fase_atual` |
| B8 | `main_menu.gd:108-118` | Ao reabrir o jogo o apelido é vazio, o botão Carregar fica desabilitado e não há como digitar o apelido para carregar. **Saves inacessíveis.** | Lista de saves do disco |

### 1.2 Progresso, save e ranking

| # | Onde | Causa e efeito | Correção |
|---|---|---|---|
| B9 | `level_2.gd:127-130` | `_restore_from_checkpoint()` está dentro de `_save_checkpoint()` e nunca roda ao carregar. | Restaurar no `_ready` |
| B10 | `level_2.gd:118-123,140-145` | Nenhum dos três puzzles tem `get_save_state`/`load_save_state`. **[executado]** Os campos não aparecem no save. | `restaurar_resolvido()` em cada puzzle |
| B11 | `level_2.gd:148`, `Global.gd:37-39` | A contagem da fase 2 é calculada com os flags da fase 1. | Dicionário `fase2` próprio |
| B12 | `level_2.gd:97-100` | Resolver o quebra-cabeça em segundo lugar não salva checkpoint (só formas e cores salvam). | Salvar após qualquer puzzle |
| B13 | `Level1Manager.gd:96-107` | Procura `Formas`, `Setas`, `Numero`, que não existem. **[executado]** Após carregar, a bola e as setas estão na posição inicial mesmo com os puzzles prontos. | Restaurar itens, setas e slots |
| B14 | `Level1Manager.gd:145,154-174` e `jogador.gd:340-347` | Dois caminhos de checkpoint. **[executado]** Se as setas são o primeiro puzzle, o manager grava com `checkpoint_alcancado=false` e 1 puzzle, enquanto `Global.checkpoint_alcancado=true`. | Só a fase salva |
| B15 | `Level1Manager.gd:124,131` | Posição do save é sobrescrita por valor fixo. O início (2238, 23) fica abaixo da imagem (px y=1033). | Usar (2319, -187), que já está na cena |
| B16 | `jogador.gd:325-335` | **[executado]** O ranking é gravado ao fim da fase 1. | Gravar só na vitória |
| B17 | `jogador.gd:50,117,333` | Tempo por relógio de parede: conta o tempo com o jogo fechado. | Acumular `delta` em `Global.tempo_total` |
| B18 | `Global.gd:114-118` | O comentário diz "mantém só o melhor tempo", mas a entrada anterior é sempre removida: um tempo pior substitui o melhor. | Guardar o menor |
| B19 | `Global.gd:33` | **[executado]** Apelido `a/b:c` causa "Erro ao salvar o jogo!" e o progresso se perde. | Sanitizar (3.1) |
| B20 | `Global.gd:4-6,61-64` | Função tipada `Dictionary` pode devolver `null`: erro em execução sem save. | Devolver `{}` |
| B21 | `Global.gd:22-25`, `main_menu.gd:50-56` | Save `.save` antigo faz `has_save_file` dar verdadeiro, mas nada o lê. | Leitura e migração (3.1) |
| B22 | `main_menu.gd:23,138` | "Carregar" ou "novo" é decidido pelo texto do placeholder, que nunca é restaurado: depois de abrir Carregar, NOVO também tenta carregar. | Estado explícito |
| B23 | `main_menu.gd:149` | Novo jogo apaga o save sem perguntar. | Confirmação |

### 1.3 Física, interação e cenas

| # | Onde | Causa e efeito | Correção |
|---|---|---|---|
| B24 | `Level1.tscn` `Paredes` | **[executado]** As colisões não batem com o desenho. Há **passagens invisíveis através de paredes pintadas**: px (605-648, ~440-470), (808-852, ~385-420) e um buraco entre a sala dos números e o arco (px x 1280-1370, y 690-830). Sem elas o mapa pintado não tem ligação. | Colisões novas e passagens desenhadas (2.2) |
| B25 | as duas fases | **[executado]** Não há limite: o jogador sai do mapa. Na fase 2 anda sobre a água. | Limites (2.2) |
| B26 | `jogador.tscn` | Colisor de corpo inteiro (125×227) em vista 3/4, e `motion_mode=0` **[executado]** (modo de plataforma, trata chão e parede de forma diferente). | Colisor nos pés, `motion_mode = 1` |
| B27 | `jogador.gd:217-257` | A posição do item solto é fixa em (-100, 104) e não é validada: pode cair dentro da parede. | Queda segura (2.4) |
| B28 | `jogador.gd:229,243` | É preciso acertar o slot com menos de 32 unidades de erro, com o item deslocado do corpo. | Encaixe por alcance (2.4) |
| B29 | `jogador.gd:244-253` | **[executado]** Número no slot certo, mas fora da ordem de colocação, fica parado sobre o slot sem encaixar e sem aviso. | Qualquer ordem de colocação; validar com 3 preenchidos |
| B30 | `jogador.gd:196-215`, `Slot.gd:15` | **[executado]** Tirar a forma do slot não desfaz `filled`: dá para completar com a peça em outro lugar. | Forma certa fica travada; número libera o slot |
| B31 | `jogador.gd:184-194,236` | Só guarda o último objeto que entrou, e zera após soltar: o item no chão só pode ser pego de novo saindo e voltando. | Reavaliar o mais próximo todo quadro |
| B32 | `jogador.gd:281` | Cada giro zera `nearby_arrow`: é preciso sair da área e voltar para girar de novo. | Remover |
| B33 | `jogador.gd:261,286` | Compara ângulos com `int()` sobre valores como 270.57. Funciona por acaso. | Passos inteiros 0..3 |
| B34 | `Level_2.tscn` (2 conexões), `level_2.gd` | **[executado]** `_on_area_2d_body_entered/exited` não existem no script; o `Callable` é inválido. | Remover as conexões |
| B35 | `puzzle_quebra_cabeca.tscn` `AreaDeAtivacao` | `puzzle_node` vazio: área sem efeito. | Remover a área e `puzzle_activation.gd` |
| B36 | `puzzle_conexao_cores.gd:52,62-88` | O pino aparece no furo da sua cor e a marca aparece no furo da ordem. Começando pelo amarelo, pino e marca ficam em furos diferentes. | Pino no furo da ordem |
| B37 | `puzzle_conexao_cores.gd:120,144` | A espera de 1,5 s sobrevive à saída da área e pode apagar uma tentativa nova. | Contador de tentativa |
| B38 | `main_menu.tscn` nó `Jogador` | **[executado]** O jogador do menu processa física: digitar o apelido o faz andar, Esc recarrega o menu e a tecla 9 do teclado numérico acessa um label nulo. | Trocar por `AnimatedSprite2D` |
| B39 | `project.godot` `[input]` | WASD e E foram colocados nas ações `ui_*`, misturando jogo e interface. | Ações próprias (2.1) |
| B40 | cenas | Música em -43 dB (quase inaudível) e sem repetição. | Autoload `Som` |
| B41 | pista dos números | "3", "2" e "1" estão pintados, mas nada diz como lê-los. Da esquerda para a direita dá 3,2,1; a resposta 2,3,1 é a leitura do sul para o norte. | Texto da pista (3.5) |
| B42 | `Level1.tscn` | `Numero3` começa em cima do `Slot_1`, os slots são invisíveis e o texto das formas está girado 90°. | 3.2 |
| B43 | `Camera2D` das fases | Zoom diferente em x e y distorce a imagem; tudo aparece em miniatura. | Câmera nova (2.5) |

### 1.4 Limpeza

- 23 arquivos `scenes/*.tmp` versionados.
- Cenas de 0 byte: `AboutPanel.tscn`, `NicknamePrompt.tscn`. `AudioStreamPlayer2.tscn` é inválida. As três causam erro na importação e na exportação **[executado]**.
- Sem uso: `PickableNumber.gd`, `SlotNumber.gd`, `PuzzleManager.gd`, `PlayerData.gd` (autoload), `quebra_cabeca_janela.tscn`.
- `debug_complete` e `_force_complete_and_rank`.

### 1.5 Suspeitas corrigidas

- "Itens irrecuperáveis": parcial. Um item solto volta a ser detectado ao sair e voltar; o risco real é cair do outro lado da parede. A correção é a mesma.
- "Checkpoint salvo antes da contagem": a contagem do manager já está atualizada. O que sai errado é o flag `checkpoint_alcancado` (B14).
- O portal da fase 1 **é** alcançável fisicamente hoje, por fora do mapa ou pelo buraco da parede. O problema é nunca ser ativado.

## 2. Física e jogabilidade

### 2.1 Controles e camadas (`project.godot`)

Remova `ui_select`, `ui_left`, `ui_right`, `ui_up`, `ui_down` e `debug_complete` de `[input]`: os padrões do Godot voltam a valer. Crie, com `physical_keycode` e `device: -1`:

| Ação | Teclado (`physical_keycode`) | Controle |
|---|---|---|
| `mover_esquerda` | A 65, ← 4194319 | eixo 0 = -1, botão 13 |
| `mover_direita` | D 68, → 4194321 | eixo 0 = +1, botão 14 |
| `mover_cima` | W 87, ↑ 4194320 | eixo 1 = -1, botão 11 |
| `mover_baixo` | S 83, ↓ 4194322 | eixo 1 = +1, botão 12 |
| `correr` | Shift 4194325 | botão 2 |
| `interagir` | E 69, Espaço 32 | botão 0 |
| `mapa` | Tab 4194306 | botão 4 |
| `dica` | H 72 | botão 3 |
| `pausar` | Esc 4194305 | botão 6 |

Copie o formato dos objetos `InputEventKey` que já estão no arquivo. `deadzone` 0.2 nas ações de mover.

Camadas (`[layer_names]`): 1 `PLAYER`, 2 `MUNDO`, 3 `interactables`, 4 `clicaveis`.

| Nó | layer | mask |
|---|---|---|
| Jogador | 1 | 2 |
| Paredes, `StaticBody2D` dos puzzles da fase 2 | 2 | 0 |
| Itens e setas (`StaticBody2D`) | 4 (camada 3) | 0 |
| `PickupDetector` | 0 | 4 |
| Áreas de ativação da fase 2 | 4 (camada 3) | 0 |
| Slots | 0 | 0 (só posição e desenho) |
| Botões, formas e peças clicáveis | 8 (camada 4) | 0 |
| Portais | 0 | 1 |

Item e seta não bloqueiam o jogador, como hoje.

Outras chaves:
```
[display]
window/stretch/mode="canvas_items"
window/stretch/aspect="keep"
[rendering]
environment/defaults/default_clear_color=Color(0.07, 0.09, 0.03, 1)
[gui]
theme/custom="res://theme/tema_jogo.tres"
```

### 2.2 Paredes, passagens e limites

Crie `scripts/paredes.gd` (`extends StaticBody2D`):

```gdscript
@export var mapa: Sprite2D
@export var retangulos: Array[Rect2] = []   # em pixels da imagem do mapa
```

No `_ready`, para cada `Rect2`: crie um `CollisionShape2D` com `RectangleShape2D` de tamanho `r.size * mapa.global_scale.abs()`; chame `add_child`; só então defina `global_transform = Transform2D(0.0, mapa.to_global(r.get_center() - mapa.texture.get_size() / 2.0))`.

Remova todos os `CollisionPolygon2D` de `Paredes` e ligue o script. **Estas listas já foram testadas** com o colisor novo: todos os itens, slots, setas, puzzles e portais são alcançáveis e não há fuga do mapa.

Fase 1 (`x, y, largura, altura`):
```
8,8,1520,157      8,8,49,1000       1483,8,47,917     8,858,889,150
437,50,43,240     435,258,213,147   605,258,43,177    435,555,213,148
435,555,43,303    57,258,220,148    233,258,44,198    57,555,220,148
233,512,44,245    808,48,44,282     808,440,342,188   1108,368,42,300
1108,368,375,148  1108,48,42,267    808,700,44,158    1108,740,42,118
1068,858,82,72    1150,742,130,183  1280,742,85,110   1365,742,165,183
-40,1016,1616,40  1528,900,40,150
```

Fase 2:
```
75,52,1390,128    75,52,28,343      75,265,145,130    443,52,35,166
330,305,28,165    220,467,138,128   443,265,354,130   767,265,30,200
547,460,250,132   547,460,30,195    443,653,134,127   443,653,30,232
192,883,281,99    192,653,28,232    18,653,202,130    20,783,172,200
935,52,33,343     1435,52,30,343    1125,265,340,130  1125,265,30,200
890,462,265,130   890,462,28,195    765,653,153,95    765,653,32,232
765,883,303,99    1040,653,28,232   1040,653,425,130
-40,-40,1616,42   -40,1016,1616,40  -40,0,42,1024     1534,0,40,1024
```

**Passagens visíveis da fase 1.** Filhos de `Sprite2D (mapafase1)`, um `Node2D` `Passagens` com seis `Sprite2D` que copiam pedaços do próprio mapa: `texture` = mapa, `centered=false`, `region_enabled=true`, `position = destino - (768, 512)`.

| Nome | `region_rect` | destino (px) |
|---|---|---|
| FaceA | 233,366,43,90 | 605,345 |
| ChaoA | 700,435,43,120 | 605,435 |
| FaceB | 1108,225,42,90 | 809,240 |
| ChaoB | 1050,335,44,110 | 808,330 |
| ChaoNumeros | 1040,700,42,40 | 1108,700 |
| ChaoSaida | 970,930,82,78 | 1068,930 |

A saída vira um caminho legível: descer pelo sul, virar à direita e entrar no arco. O buraco entre a sala dos números e o arco deixa de existir.

### 2.3 Jogador (`scripts/jogador.gd`, reescrever)

O jogador só anda, carrega e interage. Toda regra de puzzle, save e ranking sai daqui.

Cena:
- Raiz: grupo `player`, `motion_mode = 1`, `collision_mask = 2`.
- `CollisionShape2D`: retângulo 84×44, posição (0, 96).
- `PickupDetector`: círculo de raio 130, posição (0, 60).
- `Mao` (`Marker2D`): posição (0, -175).
- Sombra: `Sprite2D` ou `_draw` com elipse preta alfa 0,25 em (0, 112), atrás do corpo.

Constantes:

| Nome | Valor |
|---|---|
| `VEL_ANDAR` | 420 |
| `VEL_CORRER` | 640 |
| `ACELERACAO` | 3200 |
| `ATRITO` | 4200 |
| `FATOR_CARREGANDO` | 0.85 |
| `PES` | `Vector2(0, 96)` |
| `ALCANCE_SLOT` | 190 |
| `DISTANCIA_SOLTAR` | 80 |

Remova o `speed` das instâncias nas cenas.

Interface pública:
```gdscript
signal item_encaixado(item: Pickable, slot: Slot)
var travado := false            # sem movimento nem interação
var carregado: Pickable = null
var alvo: Node2D = null         # objeto interativo atual
func pos_pes() -> Vector2
func pegar(item: Pickable) -> void
func soltar() -> void
func largar_sem_encaixe() -> void   # usado antes de salvar e sair
```

Movimento: `Input.get_vector(...)`, depois `velocity = velocity.move_toward(dir * vel, taxa * delta)`, com `ACELERACAO` se há direção e `ATRITO` se não há. Diagonal não pode ser mais rápida.

Animação pela direção olhada: em movimento, as quatro animações atuais com `speed_scale = velocity.length() / VEL_ANDAR` (mínimo 0,6). Parado: baixo `parado_frente`, cima `parado_costa`, esquerda quadro 1 de `andando_ladoL` parado, direita quadro 0 de `andando_ladoR` parado. Passo sonoro a cada 0,32 s andando e 0,22 s correndo.

Alvo, a cada quadro de física: entre corpos e áreas do `PickupDetector` que tenham `pode_interagir`, escolha o válido mais próximo dos pés. Para itens e setas, descarte se um raio dos pés ao objeto com máscara 2 bater em parede. Ao mudar, chame `set_destaque(false)` no antigo e `set_destaque(true)` no novo, e atualize a dica do HUD. Carregando item, o alvo é o slot que o receberia; sem slot, a dica é "[E] Soltar".

Contrato dos interativos (Pickable, Seta, AreaPuzzle):
```gdscript
func pode_interagir(jogador: Node2D) -> bool
func texto_dica() -> String
func interagir(jogador: Node2D) -> void
func set_destaque(ativo: bool) -> void
```

Destaque: `modulate = Color(1.35, 1.35, 1.0)` e escala do sprite 1,06 com tween de 0,12 s; ao tirar, volta exatamente ao valor original guardado no `_ready`.

### 2.4 Itens e slots

`scripts/Pickable.gd` (`class_name Pickable extends StaticBody2D`): mantém `item_type`; adiciona `travado := false`, `slot_atual: Slot = null`, `carregado := false`.

**Não troque o pai do item.** Ao pegar: libere `slot_atual`, desabilite a colisão com `set_deferred`, `z_index = 101`, escala 0,55. Enquanto carregado, o jogador atualiza `item.global_position = Mao.global_position` a cada quadro. Ao soltar, restaure escala, `z_index = 1` e colisão.

`scripts/Slot.gd` (`class_name Slot extends Area2D`): mantém `slot_type`; adiciona `@export var aceita_qualquer_numero := false`, `ocupante: Pickable = null`.
```gdscript
func aceita(item: Pickable) -> bool      # vazio e tipo compatível
func encaixar(item: Pickable) -> void    # posição, ocupante, item.slot_atual
func liberar() -> void
func correto() -> bool                   # ocupante.item_type == slot_type
func set_destaque(ativo: bool) -> void
```
Slots de número: `aceita_qualquer_numero = true` e `_draw` de um retângulo tracejado de 190×215, cor `Color(0.14, 0.17, 0.05, 0.8)`; mais claro no destaque. Slots de forma já têm o painel desenhado; desenhe só o contorno no destaque.

`soltar()`:
1. Procure o slot mais próximo dos pés, a até `ALCANCE_SLOT`, com `aceita(item)`. Achou: `encaixar`, som e `item_encaixado.emit`.
2. Se há um slot de forma vazio no alcance, mas do tipo errado, mostre "Essa forma não encaixa aqui." e siga.
3. Posições candidatas: pés + direção olhada × 80, depois as outras três direções, depois as quatro diagonais, por fim os próprios pés. Aceite a primeira em que (a) um raio dos pés até ela com máscara 2 não bate em nada e (b) um círculo de raio 40 com máscara 2 está livre. Na primeira passada exija também não sobrepor outro item (máscara 4). Os pés sempre servem, porque o jogador está ali.

### 2.5 Câmera (`scripts/camera_jogo.gd`, em `Camera2D` das fases)

```gdscript
@export var alvo: Node2D
@export var mapa: Sprite2D
const ZOOM_JOGO := 0.6
func focar(ponto: Vector2, zoom_alvo: float) -> void
func soltar_foco() -> void
func alternar_mapa() -> void
```
- `top_level = true`, escala 1, zoom sempre igual em x e y.
- Segue o alvo com `lerp(…, 1.0 - exp(-8.0 * delta))` no `_physics_process`; começa já posicionada.
- Limita por conta própria para não mostrar fora do mapa. Se a visão for maior que o mapa em um eixo, centralize nesse eixo.
- `mapa` (Tab) alterna a visão geral: zoom `min(1152/largura, 648/altura)`, centro do mapa, transição de 0,25 s. O jogador fica travado durante a visão geral.
- `tremer(forca)`: 0,2 s, usado em erro e derrota.

## 3. Arquitetura e features

Escopo fechado: HUD, pausa, configurações, transição, som, dicas, vitória/derrota, ranking completo, lista de saves e visão de mapa. Nada além disso.

### 3.1 `Global.gd` (reescrever) — sessão, save e ranking

Autoloads, nesta ordem: `Global`, `Config`, `Som`, `Transicao`. Remova `PlayerData`.

```gdscript
const VERSAO_SAVE := 2
const TEMPO_FASE2 := 300.0
const TEMPO_MINIMO_RETORNO := 120.0
var pasta := "user://"                 # os testes trocam por "user://teste/"
var player_nickname := ""
var fase_atual := 1
var tempo_total := 0.0
var estado_fase1: Dictionary = {}
var estado_fase2: Dictionary = {}
var resultado: Dictionary = {}         # lido pela tela final

static func limpar_apelido(texto: String) -> String
func caminho_save(apelido: String) -> String
func existe_save(apelido: String) -> bool
func novo_jogo(apelido: String) -> void
func salvar() -> bool
func carregar_save(caminho: String) -> bool
func listar_saves() -> Array[Dictionary]   # {caminho, apelido, fase, resolvidos, timestamp}
func cena_da_fase() -> String
func registrar_vitoria() -> int            # posição no ranking, a partir de 1
func add_score(apelido: String, tempo: float) -> int
func load_ranking() -> Array
func load_ranking_antigo() -> Array
static func formatar_tempo(s: float) -> String   # "MM:SS"
```

**Apelido**: `strip_edges`, manter apenas letras (com acento), números, espaço, `_` e `-`; máximo 12 caracteres. Vazio após limpar é inválido. O arquivo continua `savegame_<apelido>.dat`.

**Formato v2** (JSON):
```json
{"versao":2, "nickname":"ana", "fase_atual":1, "tempo_total":83.2, "concluido":false, "timestamp":0,
 "fase1":{"formas":false,"numeros":false,"setas":false,
          "itens":{"Bola":[1284,-1883]}, "slots":{"Slot_1":"Numero2"},
          "passos":{"Seta1":0}, "jogador":[2319,-187]},
 "fase2":{"formas":false,"cores":false,"quebra":false,"tempo_restante":300,"jogador":[x,y]}}
```
Posições em coordenadas **globais**. Números de JSON voltam como `float`: converta com `int()`. Grave em `<arquivo>.tmp` e renomeie, para um desligamento não corromper o save.

**Saves antigos** (sem `versao`), migrados em memória; o disco só muda no próximo salvamento:
- `.dat`: `shape_completed`→`formas`, `number_completed`→`numeros`, `arrow_completed`→`setas`. `tempo_total = clamp(timestamp - start_time, 0, 3600)`, ou 0 se faltar campo. Ignore `position`, pois o mapa mudou, e use o início da fase. `fase_atual = 2` abre a fase 2 sem puzzles resolvidos, porque os flags antigos não dizem quais eram.
- `.save` (`FileAccess.get_var()` de um dicionário com `player_name` e os mesmos flags): mesma migração, `fase_atual = 1`, tempo 0. Só aparece se não existir `.dat` do mesmo apelido.
- Nunca apague arquivo antigo automaticamente. Um arquivo corrompido é ignorado na lista, com `push_warning`.
- `novo_jogo` sobre save existente exige confirmação. Antes de sobrescrever um save sem `versao`, copie-o para `<arquivo>.bak`.

**Ranking**: arquivo novo `ranking_completo.dat` (lista de `{"nickname","time"}`), ordenado, um registro por apelido com o **menor** tempo, até 50 entradas. `ranking.dat` antigo não é alterado; suas entradas aparecem em uma segunda seção, "Recordes antigos (só fase 1)", se houver.

**Quando salvar**: ao entrar em cada fase, após cada puzzle resolvido, ao escolher "Salvar e sair" e ao perder. Ao vencer, `concluido=true`; saves concluídos não aparecem em Carregar.

**Tempo**: a fase soma `delta` a `tempo_total` no `_process` dela, que para com o jogo pausado. Para ao cruzar o portal.

### 3.2 Fases

**Fase 1** — reescrever `Level1Manager.gd`. Nós: adicionar `HUD`, `Pausa`, `Passagens`; remover `ButtonSair`, `CanvasLayerForma`, `CanvasLayer`, `CanvasLayerFinish`, `CanvasLayerSetas`, `AudioStreamPlayer`, `Area2D/Formas/StaticBody2D` e o script embutido de `Area2D` (mantenha o sprite `Formas`, que é o painel).

```gdscript
var resolvidos := {"formas": false, "numeros": false, "setas": false}
func esta_completa() -> bool
func resolver(qual: String) -> void     # ignora repetição; som, HUD, salvar; se completa, ativa o portal
func coletar_estado() -> Dictionary
func aplicar_estado(d: Dictionary) -> void   # sem sons, sem salvar de novo
```

- Formas: forma certa encaixa e fica `travado = true`. As três encaixadas resolvem.
- Números: qualquer número em qualquer slot. Com os três cheios, se todos `correto()`, resolve e trava; senão pisca vermelho por 0,4 s, som de erro e mensagem "A ordem não está certa. Releia as pistas nas paredes.". As peças continuam nos slots e podem ser trocadas.
- Setas: `scripts/seta.gd` (`class_name Seta extends StaticBody2D`), `@export var passos_inicial`, `@export var passos_alvo`, `var passos`. Ângulo = `passos * 90`. O estado muda na hora; o giro visual é um tween de 0,15 s no `Sprite2D`. Em cena, zere a `rotation` dos nós. Seta1 inicial 0, alvo 3; Seta2 inicial 1, alvo 0; Seta3 inicial 3, alvo 1. Seta correta fica verde. As três certas resolvem e travam.
- Posição inicial dos números: Numero3 (2874, -760), Numero1 (3141, -760), Numero2 (3381, -760).
- `aplicar_estado`: ocupantes de `slots` são encaixados; os demais itens recebem a posição de `itens`. Puzzle resolvido sem `slots` (save antigo) encaixa cada item no slot correto. Setas resolvidas recebem o alvo.
- Item carregado na hora de salvar é gravado na posição dos pés.

Textos no mundo (fonte do tema, cor `Color(0.94, 0.99, 0.74)`, contorno escuro de 10 px, sem rotação, `mouse_filter = 2`):
- Formas, na face da parede em px (57-233, 292-403): "Ache as três formas\ne traga para o painel", tamanho 34.
- Setas, sobre o topo da parede em px (852-1108, 8-46): "Copie o gabarito", tamanho 48.
- Números, na face da parede em px (1150-1483, 402-514): "Três números pintados:\nleia do mais ao sul\nao mais ao norte", tamanho 52.

Mantenha os três números de pista onde estão.

**Fase 2** — reescrever `level_2.gd` com a mesma interface (`"formas"`, `"cores"`, `"quebra"`). Remova `AudioStreamPlayer`, `UI/TimerLabel` (vai para o HUD) e as duas conexões mortas. Escala do `Jogador`: `Vector2(0.477587, 0.474509)`, que dá escala global 1. Início: local (87.9, -430).

- `tempo_restante` decresce de 300. Para ao resolver o terceiro puzzle. Ao chegar a 0, derrota. Os últimos 60 s ficam em vermelho com um bipe a cada 10 s e, nos últimos 10 s, a cada segundo.
- Portal novo na arcada verde, centro em px (1310, 200), área de 110×60 px.
- Derrota: salva `tempo_restante = 0`. Tentar de novo e Carregar usam a mesma regra: puzzles resolvidos continuam e `tempo_restante = max(salvo, 120)`. Assim nenhum save fica impossível de vencer.

Áreas de ativação: `activation_area.gd` vira `class_name AreaPuzzle`, com `@export var puzzle: Node2D`, `@export var zoom_foco := 0.95` e o contrato de 2.3. Zere a posição das `Area2D` e use estas formas, em coordenadas locais de `Level2`:

| Área | Centro | Tamanho |
|---|---|---|
| Cores | (342, -387) | 240×110 |
| Formas | (1292, -517) | 360×110 |
| Quebra-cabeça (2 formas) | (1209, -72) e (1356, -187) | 320×90 e 90×260 |

**Modo puzzle**: E perto do puzzle trava o jogador (alfa 0,35), foca a câmera no puzzle e chama `set_interacao(true)`. E ou Esc sai. Ao resolver, sai sozinho após 0,8 s. Esc aqui não abre a pausa. O relógio continua. Fora desse modo os puzzles não aceitam clique.

Puzzles, todos com `signal puzzle_concluido`, `var resolvido := false`, `set_interacao(bool)`, `restaurar_resolvido()` (aparência de resolvido, sem som nem sinal):

- **Formas** (`puzzle_forma_sequencia.gd`): mantém o clique que alterna. Exponha `forma_interativa.avancar()`, usada pelo `_input_event`. Se o embaralhamento sair já resolvido, embaralhe de novo.
- **Cores** (`puzzle_conexao_cores.gd`): `apertar(cor: String)` usada pelos cliques. O pino da cor vai para o x do furo da ordem: furos em x = -270, 0 e 261, mantendo o y atual. Aceite também as teclas 1, 2 e 3. Erro: marca vermelha por 1,2 s e limpa; use um contador de tentativa para a espera antiga não apagar a nova. Ignore apertos durante a espera.
- **Quebra-cabeça** (`puzzle_quebra_cabeca.gd`): hoje cada peça alterna entre 9 imagens e podem existir peças repetidas; passa a ser **troca**. As nove peças são uma permutação de 0..8, embaralhada até nenhuma estar no lugar. `selecionar(indice: int)`: o primeiro clique marca a peça (amarelo), o segundo em outra troca as duas, o segundo na mesma desmarca. Peça no lugar fica verde claro. Nove certas resolvem.

**Portal** — `scripts/portal.gd` (`class_name Portal extends Area2D`) substitui `area_2d_(portal_saída).gd`. `signal atravessado`, `var ativo`, `func ativar(com_som := true)`. Ao ativar, verifique também se o jogador já está dentro. Desenho por `_draw`: inativo, elipse escura alfa 0,6; ativo, elipse verde `Color(0.2, 0.95, 0.5)` pulsando, com `CPUParticles2D` discreto. `@export var raio_desenho: Vector2` para caber no arco. Emita uma única vez.

### 3.3 Interface

`theme/tema_jogo.tres`: fonte `fonts/PixelifySans-VariableFont_wght.ttf`, tamanho 24.
- Botão: normal `Color(0.937, 0.988, 0.741)`, hover e foco `Color(0.878, 0.961, 0.647)` com borda `Color(0.43, 0.5, 0.15)` de 3 px, pressionado `Color(0.43, 0.5, 0.15)`, desabilitado com alfa 0,35; texto `Color(0.106, 0.149, 0.063)`, cantos de 4 px.
- Painel: fundo `Color(0.13, 0.16, 0.05, 0.94)`, borda `Color(0.71, 0.58, 0.31)` de 4 px, margem interna 16.
- Rótulo: `Color(0.937, 0.988, 0.741)`.
- Defina também LineEdit, HSlider, CheckBox e ItemList com as mesmas cores.

Cenas novas, para 1152×648, com âncoras e contêineres:

- **`scenes/hud.tscn` + `scripts/hud.gd`** (CanvasLayer 10). Topo esquerdo: nome da fase e três ícones de puzzle, escurecidos até resolver (fase 1: `quadrado.png`, `numero_um.png`, `setaRedonda.png`; fase 2: recortes de `shapes (1) (4).png`, `pinos.png`, `piece_1_1.png`). Topo direito: tempo. Topo centro: mensagem temporária. Base: dica de interação. Rodapé pequeno: "Tab mapa · H dica · Esc pausa".
  Funções: `configurar(titulo, icones)`, `marcar_resolvido(i)`, `mostrar_tempo(texto, alerta)`, `mostrar_dica_interacao(texto)` (vazio esconde), `mensagem(texto, segundos := 3.0)`. Todos os controles com `mouse_filter = 2`, senão bloqueiam os cliques nos puzzles.
- **`scenes/pausa.tscn` + `scripts/pausa.gd`** (CanvasLayer 20, `process_mode = 3`): Continuar, Configurações, Voltar ao último checkpoint, Salvar e sair. Usa `get_tree().paused`; sempre despause antes de trocar de cena. Pausa sozinha ao perder o foco da janela (não em modo headless).
- **`scenes/configuracoes.tscn` + `scripts/configuracoes.gd`**: volume da música, volume dos efeitos, tela cheia, voltar. Usada na pausa e no menu.
- **`scenes/tela_final.tscn` + `scripts/tela_final.gd`**: lê `Global.resultado = {"tipo": "vitoria"|"derrota", "tempo", "posicao"}`.
  - Vitória: "Você venceu o labirinto!", tempo total, posição, botões Ranking e Menu principal. Fundo `background.png`, tocha animada e personagem.
  - Derrota: "O tempo acabou", puzzles resolvidos, botões Tentar de novo e Menu principal.
- **`scenes/main_menu.tscn`** (refazer): `Control` de tela cheia, **sem Camera2D** e sem `Jogador` físico (use `AnimatedSprite2D`). Mantenha fundo, tocha, título e botões verdes. Botões: NOVO, CARREGAR, RANKING, CONFIGURAÇÕES, SOBRE, SAIR. Troque as `Window` por painéis internos, com Esc fechando e foco inicial para teclado e controle.
  - NOVO: apelido, aviso de erro em texto na tela, confirmação se já existe save. Enter confirma.
  - CARREGAR: lista de `listar_saves()`, mais recente primeiro: "ana — Fase 1 — 2/3". Desabilitado só se a lista estiver vazia.
  - RANKING: 10 melhores.
  - SOBRE: mantenha créditos e contato; versão "2.0"; crédito da música "GarnaVutka – Moment of Inspiration"; lista de controles.
  Mantenha o `uid` da cena, porque `run/main_scene` aponta para ele.

O primeiro botão de cada painel recebe `grab_focus()`.

### 3.4 Transição, configurações e som

- **`scripts/transicao.gd`** (CanvasLayer 100, `process_mode = 3`): `func trocar(caminho: String) -> void`, com escurecer 0,3 s, trocar e clarear 0,3 s. `var duracao := 0.3` (testes usam 0). Ignora chamada durante uma troca. Bloqueia cliques enquanto troca. Toda mudança de cena passa por aqui.
- **`scripts/config.gd`**: `user://config.cfg` com `ConfigFile`; `musica` 0,6, `efeitos` 0,8, `tela_cheia` falso. Respeita `Global.pasta`. Aplica em barramentos com `linear_to_db`, mudo quando 0.
- **`scripts/som.gd`**: cria os barramentos `Musica` e `Efeitos` por código. Música única entre cenas, repetindo por `finished.connect(play)`, em -14 dB. Mantenha `process_mode = 3`.
  `func tocar(nome: String) -> void`, com 6 `AudioStreamPlayer` em rodízio. Nome desconhecido só gera `push_warning`. `sucesso` usa `som_sucesso.mp3`. Os outros são `AudioStreamWAV` de 16 bits, 22050 Hz, gerados uma vez no `_ready`, com ataque de 5 ms e queda para não estalar:

| Som | Receita |
|---|---|
| `passo` | ruído filtrado, 50 ms, volume 0,12 |
| `pegar` | onda quadrada 440→660 Hz, 90 ms |
| `soltar` | quadrada 330→220 Hz, 90 ms |
| `encaixe` | 523 + 784 Hz, 160 ms |
| `girar` | quadrada 300 Hz, 60 ms |
| `clique` | 700 Hz, 40 ms |
| `erro` | quadrada 196→147 Hz, 280 ms |
| `alerta` | 880 Hz, 80 ms |
| `portal` | 262, 330, 392, 523 Hz em sequência, 600 ms |
| `derrota` | 392, 330, 262, 196 Hz em sequência, 800 ms |

### 3.5 Dicas

Tecla H, exibida pelo HUD por 6 s. Custa 15 s em `tempo_total` (não no relógio da fase 2) e a mensagem termina com "(+15 s)". Vale para o puzzle não resolvido mais próximo. Repetir a mesma dica na mesma sessão não custa de novo.

| Puzzle | Texto |
|---|---|
| Formas (1) | Triângulo a sudoeste, círculo ao norte, quadrado a nordeste. |
| Números | Comece pelo número pintado mais ao sul e termine no mais ao norte. |
| Setas | Esquerda, cima, direita. |
| Formas (2) | Cada linha usa uma única forma: círculos, quadrados, triângulos. |
| Cores | Vaso, cristal e tapeçaria: siga as cores da esquerda para a direita. |
| Quebra-cabeça | Monte primeiro os cantos; peça verde está no lugar certo. |

Confira que as pistas Vaso, Cristal e Tapeçaria (px 41, 600 e 816) continuam visíveis na fase 2.

## 4. Finalização

**Fluxo**: menu → apelido → fase 1 → 3 puzzles → portal → fase 2 → 3 puzzles → portal → vitória → ranking → menu. Tempo esgotado → derrota → tentar de novo ou menu. Em toda tela existe saída para o menu.

Mensagens: ao entrar, "Fase 1 — A Masmorra" e "Fase 2 — As Ruínas"; ao abrir o portal da fase 1, "O portal abriu! Saia pelo sul e siga à direita."; na fase 2, "O portal abriu! Siga até o arco verde.".

**Apagar** (com `git rm`, e o `.uid` junto quando houver): todos os `scenes/*.tmp`; `AboutPanel.tscn`, `NicknamePrompt.tscn`, `AudioStreamPlayer2.tscn`, `ParabensDialog.tscn`, `quebra_cabeca_janela.tscn`; `ParabensDialog.gd`, `PickableNumber.gd`, `SlotNumber.gd`, `PuzzleManager.gd`, `PlayerData.gd`, `puzzle_activation.gd`, `area_2d_(portal_saída).gd`. Antes, procure cada nome com `grep` nas cenas e scripts.

**Manter** as imagens sem uso (`puzzles.png`, `cristal_amarelo.png`, `seta_verde.png`, `shapes.png`, `tileset_fase2.png`): são material do autor. Ficam fora só da exportação.

**`.gitignore`**: acrescente `*.tmp`, `build/` e `/tests/saida/`.

**`export_presets.cfg`**: preset `Windows Desktop`, x86_64, `embed_pck=true`, `export_path="build/labyrinth_trials.exe"`, `application/modify_resources=false`, `exclude_filter` com `tests/*, *.md` e as imagens sem uso. Já verifiquei que este formato de preset gera um pacote que abre com `--export-pack`. **Não há modelos de exportação instalados**, então o `.exe` não pode ser gerado agora.

**`README.md`**: o que é o jogo, uma imagem, controles, como abrir no Godot 4.4+, objetivos **sem revelar as soluções**, como rodar os testes, como instalar os modelos e exportar, onde ficam os saves, créditos (Lucas Rodrigues, Breno Coelho, música GarnaVutka). Não invente licença. A imagem vem do teste visual: `docs/tela_fase1.png`, com um arquivo `.gdignore` em `docs/`.

## 5. Ordem de implementação

Rode a verificação ao fim de cada etapa. Não avance com erro de script.

1. **Limpeza e base**: apagar arquivos, `.gitignore`, `project.godot` (ações, camadas, tema, janela, autoloads). *Aceite*: importa sem nenhum `ERROR` do projeto.
2. **Global, Config, Som, Transicao** e testes de save, migração e ranking. *Aceite*: T1 a T4 passam.
3. **Física**: jogador, `paredes.gd`, passagens, câmera. *Aceite*: T5 e T6.
4. **Fase 1**: Pickable, Slot, Seta, Portal, manager, restauração. *Aceite*: T7 a T9.
5. **Fase 2**: áreas, modo puzzle, três puzzles, relógio, portal, restauração. *Aceite*: T10 a T13.
6. **Interface**: tema, HUD, pausa, configurações, menu, tela final, dicas. *Aceite*: T14 e T15 e as capturas.
7. **Acabamento**: sons, mensagens, README, preset. *Aceite*: tudo passa e `--export-pack` termina sem erro.

## 6. Testes

### 6.1 Como rodar (Git Bash)

```bash
P=/c/Users/lusca/Documents/lab-lucas/labyrinth_trials
S=/c/Users/lusca/AppData/Local/Temp/claude/s/175505602618/scratchpad
G="/c/Users/lusca/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
rm -rf "$S/impl_teste"; mkdir -p "$S/impl_teste" "$S/appdata"
(cd "$P" && tar --exclude=.git --exclude=.godot -cf - .) | tar -xf - -C "$S/impl_teste"
export APPDATA="$(cygpath -w $S/appdata)" LOCALAPPDATA="$(cygpath -w $S/appdata)"   # isola user://
"$G" --headless --path "$S/impl_teste" --import
"$G" --headless --path "$S/impl_teste" res://tests/teste_fluxo.tscn; echo "saida=$?"
```

Rode como **cena**, não com `--script`, para os autoloads funcionarem. O nó de teste precisa sair da cena atual e ir para `get_tree().root` antes da primeira troca de cena, senão é apagado junto. Os arquivos `.gd.uid` criados na cópia para scripts novos podem ser copiados de volta; nada mais.

### 6.2 `tests/teste_fluxo.gd` e `.tscn`

No início: `Global.pasta = "user://teste/"` (criar e esvaziar **apenas** essa pasta), `Transicao.duracao = 0`. Função `verificar(cond, nome)` imprime `OK`/`FALHOU` e conta. Termina com `get_tree().quit(1 if falhas > 0 else 0)`. Um limite global de 180 s encerra com falha.

Use a entrada real sempre que possível: `Input.action_press`/`action_release` para andar e interagir **[executado: funciona em headless]**; cliques com `get_viewport().push_input(evento, true)`, na posição `get_canvas_transform() * global_position` **[executado: funciona em headless]**. Teleportar o jogador para perto do alvo é permitido; chamar `resolver()` direto no fluxo principal, não.

| # | Verifica |
|---|---|
| T1 | `limpar_apelido`: `"a/b:c"`, `"../x"`, espaços, acentos, 40 caracteres, só símbolos → vazio |
| T2 | Salvar, zerar e carregar devolve estado igual; arquivo corrompido não derruba e não aparece na lista |
| T3 | Migração de `.dat` antigo de fase 1, de `.dat` antigo de fase 2 e de `.save` binário; o arquivo antigo continua no disco |
| T4 | Ranking: ordem, melhor tempo mantido após um pior, `ranking.dat` intacto |
| T5 | Alcance: busca em largura com o colisor 84×44 e passo 20 a partir do início; todo item, slot, seta, área de puzzle e portal a até 100 unidades dos pés; nenhuma célula fora da imagem |
| T6 | Movimento: diagonal não passa da velocidade; acelera e para em menos de 0,3 s; correr é mais rápido; não atravessa parede a 640 por 2 s |
| T7 | Fase 1 inteira por entrada real, começando com números em ordem errada (não resolve), corrigindo depois; girar a mesma seta 4 vezes sem sair do lugar |
| T8 | Soltar item encostado em 8 paredes diferentes: item sempre fora de parede e pode ser pego de novo |
| T9 | Portal inativo não troca de cena; ativo leva à fase 2, com o jogador no início dela |
| T10 | Cada puzzle da fase 2 por clique real, incluindo erro no de cores e troca no quebra-cabeça; clique fora do modo puzzle não faz nada |
| T11 | Vitória só após o portal; tela final com tempo e posição; ranking com uma entrada |
| T12 | Derrota com `tempo_restante = 0.05`; "Tentar de novo" mantém resolvidos e dá 120 s |
| T13 | **Cada checkpoint**: nas 6 ordens de resolução de cada fase, após 1 e 2 puzzles, carregar pelo menu; puzzles, itens e setas corretos; dá para terminar. Repita com save feito após os 3 puzzles: o portal já abre ativo |
| T14 | Pausa congela `tempo_total` e `tempo_restante`; "Salvar e sair" com item na mão recarrega com o item acessível |
| T15 | Menu: Carregar habilitado com `player_nickname` vazio e save em disco; abre a fase certa; volume persiste |

Em T13, aqui sim, `resolver()` direto é aceitável para montar os estados.

A saída não pode ter `SCRIPT ERROR` nem `ERROR:` do projeto. São toleradas as mensagens de vazamento de recurso no encerramento.

### 6.3 Capturas (`tests/capturas.tscn`)

Rode sem `--headless`, com `--position 50,50`; após `await RenderingServer.frame_post_draw`, salve `get_viewport().get_texture().get_image()` em `tests/saida/`. Abra e olhe cada imagem.

- [ ] Menu, apelido, carregar, ranking, configurações e sobre: nada cortado, fonte pixel em tudo.
- [ ] Fase 1 no início, visão de mapa e as quatro passagens: chão contínuo, sem parede fantasma.
- [ ] Item na mão, item em destaque, slot em destaque, dica embaixo.
- [ ] Textos do mundo legíveis com zoom 0,6 e dentro das paredes.
- [ ] Portal inativo e ativo nas duas fases, encaixado no arco.
- [ ] Modo puzzle dos três puzzles: puzzle inteiro na tela, sem o HUD por cima.
- [ ] Relógio em vermelho, pausa, vitória e derrota.
- [ ] Câmera nos quatro cantos: sem área vazia. Proporção igual em x e y.
- [ ] Personagem atrás e na frente das paredes: pés nunca dentro da parede.

## 7. Riscos

| Risco | Cuidado |
|---|---|
| Só há 4.8 para testar | Evitar API nova; o dono abre uma vez no 4.4 antes de publicar |
| `Level2` tem escala diferente em x e y | Calcular distâncias e posições em coordenadas globais |
| Sinais de física durante troca de cena ou mudança de colisor | `set_deferred` e `call_deferred` |
| Restaurar estado disparar conclusão, som ou save | `aplicar_estado` e `restaurar_resolvido` são silenciosos |
| Controles do HUD bloquearem cliques | `mouse_filter = 2`; T10 cobre |

## 8. Desvios

Implementado e testado em Godot 4.8 (cópia do projeto). **Não testado no 4.4.**

**Ambiente**
- Numa importação do zero (sem `.godot`), o Godot 4.8 imprime 7 linhas `ERROR` sobre o tema e a fonte, porque lê o tema do projeto antes de importar a fonte. A segunda importação sai limpa. O aceite da etapa 1 vale a partir dela.

**Jogo**
- Fase 2: início em local (87.9, -442), não (87.9, -430), onde o colisor dos pés entrava cerca de 10 px num retângulo de parede.
- Voltar ao checkpoint mantém o maior `tempo_total`, para o checkpoint não melhorar o ranking.
- `Portal` ganhou `deslocamento_desenho`, para a elipse ficar no arco sem mover a área de detecção.
- `AreaPuzzle` ganhou `deslocamento_foco`. No puzzle de cores (zoom 0,85) os pinos passavam por baixo do HUD.
- No modo puzzle, o puzzle aberto fica com `z_index` acima do personagem translúcido, que cobria as peças.
- Peças do quebra-cabeça ganharam fundo opaco. Várias são quase só transparência e o verde de "peça certa" ficava invisível.
- Ícones do HUD têm fundo claro e menos escurecimento; o ícone de formas usa o recorte justo da figura.
- Recortes de `spriteJogador.png` e `spriteJogador1.png` ajustados em 1 px para tirar riscos que apareciam sobre o personagem.
- Caixa "Tela cheia" com ícones gerados por código, porque os padrões sumiam no fundo escuro.
- `camera.reposicionar()` também cancela a animação do mapa.
- O nó `Area2D` do painel da fase 1 virou `PainelFormas` (`Node2D`).
- Cenas extras: `painel_ranking.tscn` (menu e tela final), `personagem.tscn` e `tocha.tscn`.
- A tela de derrota não mostra tocha nem personagem.

**Testes**
- T8: o ponto da parede 2 mudou de y=450 para y=800 (px). O antigo ficava ao lado do encaixe do círculo: a bola era encaixada corretamente (e travada), em vez de solta no chão.
- T9: o teste passou a soltar a tecla assim que a fase 1 sai, senão ela movia o jogador já na fase 2.
- T16 (novo): dica e custo, visão de mapa e voltar ao checkpoint.
- `tests/capturas.gd` estende o teste de fluxo para reaproveitar os auxiliares.

**Não verificado**
- Godot 4.4; exportação do `.exe` (sem modelos instalados); controle físico; áudio de ouvido; partida completa jogada por uma pessoa.

**Revisão final:** `Pista_Vaso` foi para (181, -597), porque no canto original ficava sempre sob o HUD. Perder o foco da janela agora pausa também no modo puzzle.
