# PLANO DE ARTE — Labyrinth Trials

Documento para quem vai executar. Leia antes a seção 0 do `PLANO.md`; as regras de trabalho de lá valem aqui (Godot 4.4, nunca abrir a pasta original no 4.8, nada baixado, commit só quando pedirem). Se algo não funcionar, faça a menor adaptação possível e registre em "Desvios", no fim.

**Referência aprovada de estilo:** `docs/arte/amostra_fase1.png`, `docs/arte/amostra_fase2.png` e `docs/arte/antes_depois.png`. Elas são recortes dos mapas inteiros gerados por `ferramentas/arte/`, com as mesmas funções que a execução vai usar.

```bash
python -B ferramentas/arte/amostra.py     # regenera as duas amostras (Pillow + numpy)
```

### O que já existe e o que falta

| Arquivo em `ferramentas/arte/` | Estado |
|---|---|
| `nucleo.py` | Pronto: rampas de cor, primitivas, contorno, ruído |
| `dados/fase1.json`, `dados/fase2.json` | Pronto: paredes, água, moldura e conversão, copiados das cenas atuais |
| `terreno.py` | Pronto para os dois mapas inteiros. Falta: quadros de água, beirada da lagoa, arcos, área externa |
| `objetos.py` | Pronto: 3 formas, 3 números, setas, gabarito, 3 pistas, painel de cores, tocha, barril, caixote, entulho, corrente, teia, poça, samambaia, arbusto, vitória-régia, coluna. Falta: seção 3 |
| `personagem.py` | Folha completa. Falta refazer os braços da pose de carregar (3.1) |
| `luz.py` | Pronto: texturas de luz e simulação |
| `interface.py` | Protótipo do HUD |
| `gerar_tudo.py` | **Criar**: escreve tudo em `res://arte/` |

## 1. Direção de arte

### 1.1 Densidade de pixel

| Medida | Valor |
|---|---|
| 1 pixel de arte | **5 unidades do mundo** = **3 pixels de tela** com zoom 0,6 em 1152×648 |
| Tela em pixels de arte | 384×216 |
| Personagem | cerca de 48 px de altura (hoje: 227 unidades = 45 px) |
| Escala global de todo sprite do mundo | exatamente `Vector2(5, 5)` |

384×216 multiplica por número inteiro em 1152×648 (3), 1536×864 (4), 1920×1080 (5), 2304×1296 (6) e 3840×2160 (10). Em 1366×768 e 2560×1440 a multiplicação não é inteira e alguns pixels ficam 1 px mais largos. É aceitável; não mude o modo de esticar.

**Contra tremor:**
- O canto do mapa desenhado fica em múltiplo de 5: fase 1 em (10, -2290), fase 2 em (-70, -2350). A diferença para o mapa atual é menor que 2 unidades.
- A câmera arredonda a posição final para o pixel de tela: `global_position = (centro * z).round() / z`. O valor contínuo continua em `_centro`; só o que vai para a tela é arredondado. O viewport tem lados pares, então o centro inteiro basta.
- `rendering/2d/snap/snap_2d_transforms_to_pixel=true`.
- Zooms de foco passam a valores inteiros: **0,8** (4 px) no puzzle de cores e **1,0** (5 px) nos outros dois. Durante a transição o zoom é fracionário; não há como evitar.
- Nunca gire nem escale um sprite por valor fracionário. Isso substitui três efeitos atuais: escala 1,06 no destaque, 0,55 do item carregado e a rotação das setas (3.2).

### 1.2 Luz, contorno e volume

- Luz do **noroeste** no desenho: aresta norte e oeste clara, sul e leste escura. Sombra projetada para sudeste: 11 px na fase 1 e 10 px na fase 2.
- Volume por **faixas de cor da rampa**, nunca por gradiente. Sombra no chão troca o índice da rampa (fase 1) ou esfria a cor em (0,56; 0,64; 0,78) (fase 2).
- Contorno externo de 1 px, quase preto, em tudo que tem volume ou importa: paredes, itens, personagem, adereços. Manchas de chão, musgo, terra e grama não têm contorno.
- **Proibido:** sortear cor por pixel, desfoque, gradiente liso, antisserrilhado e preto puro.
- Toda variação é por bloco (tom da laje), por mancha (ruído com limiar) ou por carimbo (tufo, pedrinha).

### 1.3 Contraste

1. Itens e pistas usam rampas **exclusivas** (`vermelho`, `amarelo`, `verde`, `azul`, `laranja`, `osso`). O cenário não usa essas rampas; as flores do chão são brancas. Exceções conscientes: os LEDs e joias do próprio puzzle.
2. Itens, pistas, puzzles e textos do mundo **não escurecem** com a luz ambiente (seção 4.3).
3. O azul do cachecol é só do personagem.
4. Teste objetivo: a diferença de luminância (0–255) entre a cor média do item e a do chão num raio de 20 px é de pelo menos 40, ou a diferença de saturação HSV é de pelo menos 0,35.

### 1.4 Paletas

Do escuro para o claro. A fonte é o dicionário `R` de `nucleo.py`; mude lá, não aqui.

| Fase 1 | Cores |
|---|---|
| Chão | `13160d 212515 31351e 434728 555831 68693d 7f7d4d` |
| Topo da parede | `1f2010 383719 545128 706a38 8c854b a79f62 c6bd82` |
| Face da parede | `0c100b 171d12 232c1b 313c25 414e30 53623c 6a7a4c` |
| Musgo | `18270f 263e15 38591c 517826 719635 99b64c` |

| Fase 2 | Cores |
|---|---|
| Grama | `0f2a22 173d29 22532e 316a33 47833a 669d43 93b955` |
| Terra | `33251a 4d3824 6b5032 886a43 a48557 bfa273` |
| Topo (arenito) | `43352a 65523b 8b7350 af9468 ccb282 e2cf9f f4e8c4` |
| Face (tijolo) | `1d1a1c 312a2a 49403b 63564b 7d6d5c 97866f b2a288` |
| Água | `0a2433 0e3845 145058 1e6d6e 3b918a 74bda9 d0f0dc` |
| Folhagem | `0d2620 143a28 1f522c 317034 4f913c 7eb44a b5d46a` |

| Itens e pistas | Cores |
|---|---|
| Vermelho | `3f0b14 731420 ad2229 de4236 f87a58 ffc09a` |
| Amarelo | `4a2806 84500b c98613 f3b923 ffdf5a fff6b8` |
| Verde | `072f1e 0b5230 148047 2cb35c 6fdc7c c4f7b0` |

As formas mantêm a identidade: círculo verde, quadrado vermelho, triângulo laranja.

## 2. Cenário

### 2.1 Decisão: mapa gerado por código, não `TileMapLayer`

O chão e as paredes são desenhados por módulos (lajes, tijolos, pedras de topo) sobre a geometria atual e exportados em pedaços. **Não** use `TileMapLayer`.

Motivos:
- As paredes não cabem em grade: verticais de 102 unidades na fase 1 e 59 na fase 2, em posições quaisquer. Encaixá-las em 80 ou 40 unidades moveria paredes em até 20 unidades, com risco para puzzles, saves e testes.
- Autotile para topo, face, cantos, pontas e sombra das duas espessuras pede perto de 100 tiles por fase e ainda repete visivelmente.
- O mapa inteiro é pequeno: 731×459 e 644×432 pixels de arte.
- A parede desenhada e a colisão saem do mesmo arquivo, então não podem divergir.

Custo assumido: o mapa não é editável pintando no editor do Godot. Para mudar uma parede, edite `dados/<fase>.json` e rode `gerar_tudo.py`. Escreva isso no README.

### 2.2 Fonte única e colisão

`dados/<fase>.json` tem `retangulos` (paredes), `agua` e `moldura`, em pixels da imagem antiga (1536×1024), a mesma unidade usada hoje na cena e nos testes.

- `gerar_tudo.py` copia o arquivo para `res://arte/faseN/mapa.json` e acrescenta `abas`, `oclusores`, `tochas` e `aderecos`.
- `paredes.gd` troca `retangulos` por `@export_file("*.json") var dados`, lê as três listas e cria os mesmos `CollisionShape2D`, com a mesma conta. Remova `retangulos` das cenas. **A colisão não muda nem uma unidade.**
- O desenho arredonda cada borda para o pixel de arte: diferença máxima de 2,5 unidades mais o ajuste do canto do mapa.

Topo e face são deduzidos (classe `Mapa`): em cada coluna, os últimos `FACE` pixels de um trecho sólido são a face; o resto é topo.

| | Fase 1 | Fase 2 |
|---|---|---|
| Altura da face | 48 px | 40 px |
| Topo mínimo | 7 px | 7 px |
| Aba (topo que avança para o norte) | 6 px | 5 px |

### 2.3 Peças da fase 1

| Peça | Especificação |
|---|---|
| Lajes | Fiadas de 14–20 px, larguras de 16–32; 18% das altas partidas em duas; 4 tons por mancha grande |
| Desgaste | Rachadura longa em 5%, lasca de canto em 14%, cantos gastos em 70% |
| Musgo no chão | Nas juntas e perto das paredes, com tufinhos de 3 px |
| Face | Tijolos de 10–20 px em fiadas de 8, contadas a partir da base; 5 px de sombra sob o beiral; rodapé escuro; fios de musgo |
| Topo | Pedras de 13–23 px ao longo da parede; aresta sul brilhante; cantos e pontas saem da máscara |
| Sombra de contato | 3 px sob a face, mais a projetada |
| Saída | Arco de pedra de 60×62 px sobre o vão em (608–649, 332–414), interior escuro com 3 degraus descendo |
| Fora das paredes | Rocha escura (índices 0–1 do chão), sem lajes |

### 2.4 Peças da fase 2

| Peça | Especificação |
|---|---|
| Grama | 3 tons em manchas, borda serrilhada em lâminas; tufos a cada 9 px, mais densos no tom claro |
| Terra | Manchas nos corredores, aresta norte escura, pedrinhas |
| Calçamento antigo | Grupos de 1–3 pedras de 8–13 px |
| Flores | Brancas, em grupos de 2–4 |
| Face e topo | Tijolos de 8–16 em fiadas de 6; arenito; hera em cordões com folhas aos pares |
| Água | `pintar_agua(quadro)`: **4 quadros**, 5 por segundo, 73×84 px; sombra de 5 px da parede; linha de espuma |
| Beirada da lagoa | **Falta**: pedras de 6 px a oeste e ao sul, com junco em 4 pontos |
| Portal | Arco de arenito de 52×48 px centrado em (549, 60), com hera |
| Fora das paredes | Arbustos densos junto à moldura, para o limite do mundo parecer mata |

### 2.5 Camadas exportadas

Coordenadas em pixels de arte. Mundo = canto do mapa (1.1) + 5 × posição.

| Saída em `res://arte/faseN/` | Uso |
|---|---|
| `chao_X_Y.png` | Pedaços de 128×128. O pedaço menor também evita o limite de luzes por item |
| `parede_X_Y.png` | Topo e face, mesmos pedaços, com transparência |
| `aba_NN.png` | Uma faixa por borda norte contínua, ordenada em y |
| `agua.png` | 4 quadros lado a lado (fase 2) |

## 3. Sprites

Todos com `centered = false` ou tamanho par, para cair na grade. Tamanhos em pixels de arte, com contorno.

### 3.1 Personagem

Menino de cabelo escuro em cuia, como hoje; ganha túnica verde-escura, cinto, mochila, botas e cachecol azul. O azul resolve o problema atual: roupa preta em fundo escuro.

- Folha `arte/personagem.png`: quadros de **32×50**, pés na linha 48. Colunas: 4 parado e 6 andando. Linhas: baixo, cima, esquerda, direita; depois as mesmas quatro carregando.
- `AnimatedSprite2D`: `scale = (5, 5)`, `centered = false`, `position = (-80, -122)`. Assim os pés ficam em +118, na base do colisor atual. Colisor, detector e `Mao` não mudam.
- Animações: `parado_*` (3 quadros/s), `andar_*` (10 quadros/s em `VEL_ANDAR`, mantendo o `speed_scale` atual), `carregar_parado_*` e `carregar_andar_*`, com sufixos `baixo`, `cima`, `esquerda`, `direita`.
- Som de passo nos quadros 0 e 3 de `andar`, pelo sinal `frame_changed`, com intervalo mínimo de 0,18 s.
- **Refazer:** na pose de carregar os braços somem atrás da cabeça. Aumente o quadro para 32×58 (`position.y = -162`) e desenhe antebraço e mãos **por cima** do cabelo, com as mãos na linha 6.
- Conhecido: `esquerda` é o espelho de `direita`, então o brilho do cabelo inverte. Aceitável.
- Atualize também `personagem.tscn` (menu e vitória).

### 3.2 Itens e pistas

| Objeto | Tamanho | Mudança de comportamento |
|---|---|---|
| Formas | 28×28 | — |
| Números | 38×44 | Placa de pedra com algarismo claro |
| Setas | 38×39 | 4 quadros (`frame = passos`), sem girar o sprite; versão verde quando certa. Giro: 2 quadros em que o disco desce 1 px |
| Gabarito | 108×48 | Sobe para o centro da face, em (464, 51), para não invadir o chão. As setas não se movem |
| Pistas 3, 2, 1 | 18×24 | `Sprite2D` no lugar dos `Label`, mesmas posições. O 2 fica no chão: tinta gasta |
| Painel das formas | 44×82 | Madeira com três rebaixos no contorno de cada forma, na cor dela escurecida, centrado nos `Slot_*` atuais |
| Slots de número | 40×46 | Rebaixo de pedra com cantoneiras; acesas no destaque; vermelhas no erro. Substitui o tracejado |
| Vaso | 24×42 | Vermelho |
| Cristal | 26×50 | Amarelo, com luz própria |
| Tapeçaria | 26×40 | Verde com losango |

- **Destaque:** textura `<nome>_destaque.png` com contorno `fff6b8`, no lugar da escala 1,06. O contrato `set_destaque` continua igual.
- **Item carregado:** mantém escala 1. Os números trocam para uma versão `_mao` de 22×26; as formas usam a mesma textura.

### 3.3 Puzzles da fase 2

Os nós, posições, áreas de clique e a lógica não mudam. Troque só texturas e calcule a escala local para dar escala global 5 (6.2).

- **Cores** (94×88): pronto. Pinos viram esferas coloridas dentro do furo. As marcas de certo e errado viram uma luz de 6×6 sob cada furo, verde ou vermelha, com símbolo (visto ou xis) para não depender só da cor.
- **Formas** (84×72): moldura de pedra; nove casas a cada 26×22 px. Círculo azul, quadrado vermelho e triângulo amarelo, em volume, com 18×18.
- **Quebra-cabeça** (92×90): moldura de pedra e nove peças de **22×22** (110 px na tela com zoom 1,0). Um motivo grande por peça:

| | Coluna 0 | Coluna 1 | Coluna 2 |
|---|---|---|---|
| Linha 0 | Sol amarelo em céu claro | Topo do arco com hera, céu lilás | Lua branca em céu azul-escuro |
| Linha 1 | Coluna de arenito e cristal amarelo | Portal verde brilhando | Muro escuro com tocha acesa |
| Linha 2 | Lagoa com vitória-régia | Personagem de costas no caminho | Vaso de flores vermelhas |

  O horizonte, o arco e o caminho atravessam as peças, para a imagem montada fazer sentido. Peça certa: moldura verde de 1 px com um visto no canto. Peça marcada: moldura amarela de 2 px. **Aceite:** as nove peças diferem duas a duas em pelo menos 45% dos pixels, com distância RGB acima de 40.

### 3.4 Adereços

| Adereço | Colisão | Onde |
|---|---|---|
| Barril, caixote | Sim, retângulo da base (22×8 e 28×10 px) | Fase 1, cantos de salas |
| Coluna quebrada | Sim, 24×8 px | Fase 2, no máximo 3 |
| Braseiro (20×26, **falta**) | Sim, 14×6 px | Fase 2 |
| Entulho, poça, teia, corrente, ossos | Não | Fase 1 |
| Samambaia, arbusto, vitória-régia | Não | Fase 2; arbusto balança 1 px quando o jogador passa |

Regras:
- Adereço com colisão só em canto de sala, a 100 unidades ou mais de item, slot, seta, área de puzzle e portal, e deixando livres 200 unidades de passagem.
- As posições ficam em `aderecos` no JSON. Comece pelas usadas em `amostra.py`.
- Um save v2 pode ter o jogador ou um item onde agora há um barril. Ver 6.4.

## 4. Luz e atmosfera

### 4.1 Conferido no motor

Montei a cena da amostra em uma cópia, no **Godot 4.8 com `gl_compatibility`**, usando `CanvasModulate`, `PointLight2D` e `LightOccluder2D`. O resultado teve diferença média de 2,4 (fase 1) e 4,9 (fase 2) em 255 para a imagem gerada em Python. Na fase 2 a diferença maior vem do sol, dos vaga-lumes e da vinheta, que não montei no motor. **Não foi testado no 4.4.**

### 4.2 Montagem

| Elemento | Valores |
|---|---|
| `CanvasModulate` fase 1 | `Color(0.64, 0.65, 0.57)` |
| `CanvasModulate` fase 2 | `Color(0.93, 0.97, 1.0)` |
| Tocha | Raio 108 px (540 unidades), cor `(1.0, 0.62, 0.27)`, energia 1,05, mistura aditiva, sombra com cor `Color(0, 0, 0, 0.88)` |
| Luz do jogador, fase 1 | Raio 74, `(1.0, 0.84, 0.58)`, energia 0,42, sem sombra, nos pés |
| Cristal | Raio 56, `(1.0, 0.78, 0.25)`, energia 0,34, sem sombra |
| Portal ativo | Raio 70, `(0.3, 1.0, 0.6)`, energia de 0,7 a 0,9 pulsando |
| Textura | `luz.textura_luz(raio)`: 9 degraus, exportada já ampliada 5× (a textura de luz não aceita filtro nearest) |
| Oclusores | Retângulos do **topo** das paredes, sem a face: 27 na fase 1 e 26 na fase 2 |

- A luz da tocha nasce 14 px abaixo da chama, à frente da face, para iluminar a parede e o chão.
- Tremulação: energia = base × (1 + 0,07·sen(7t + f) + 0,04·sen(13t + 2f)), com `f` diferente por tocha. No máximo 11% e abaixo de 3 Hz, para não incomodar quem é fotossensível.
- Chama animada: 4 quadros, 8 por segundo.

Tochas da fase 1 (centro do sprite, todas conferidas sobre faces): (120,47) (306,47) (660,47) (394,122) (298,166) (121,178) (455,254) (537,274) (268,288) (121,314) (572,392) (685,392).

Braseiros da fase 2 (base): (520,92) (578,92) (560,360). Confira os três contra as regras de 3.4.

### 4.3 O que não escurece

Itens, setas, gabarito, pistas, puzzles e `Label` do mundo usam um `CanvasItemMaterial` com `light_mode = UNSHADED`. No 4.8, isso ignora também o `CanvasModulate`: a cor sai igual à do arquivo. Se no 4.4 eles escurecerem, multiplique o `modulate` pelo inverso da cor ambiente; deixe a constante `COMPENSAR_AMBIENTE := false` em `arte.gd`.

### 4.4 Ar

- **Fase 1:** poeira com `CPUParticles2D`, 26 partículas de 1 px de arte, quase paradas, seguindo a câmera.
- **Fase 2:** 14 vaga-lumes (ponto de 1 px e halo aditivo de raio 7), em volta de pontos fixos; manchas de sol no chão com limiar de ruído, **só fora das paredes e das sombras** (já em `amostra.py`; exporte como `sol.png` em mistura aditiva, com deriva de 1 px a cada 2 s).
- Brilho de água: os quadros animados mais 5 faíscas claras.
- Vinheta em 6 degraus, força 0,42, em `ColorRect` com shader, numa `CanvasLayer` **abaixo** do HUD.

### 4.5 Limites e opção

- Até 12 luzes com sombra por fase e até 15 luzes tocando o mesmo item; até 60 partículas vivas.
- Meta: 60 quadros/s em 1920×1080 com vídeo integrado. **Não medi desempenho.** Meça e registre.
- Nova opção em Configurações, **"Efeitos visuais": Completos / Reduzidos**. Em `config.cfg`: `[video] efeitos_visuais`, padrão `completos`, com sinal `Config.efeitos_mudaram`.
- Reduzidos: sem sombra de luz, tremulação, partículas, vaga-lumes nem vinheta; ambiente da fase 1 em `Color(0.82, 0.83, 0.75)`. Vale na hora, sem reiniciar a fase.

### 4.6 Ordem em y

- Raiz da fase com `y_sort_enabled = true`. Jogador, abas e adereços em pé ficam com `z_index = 100`, o valor atual do jogador. Chão, parede e itens ficam abaixo disso.
- O pé do jogador está 96 abaixo da origem dele, e mudar a origem quebraria os saves. Por isso os outros é que se ajustam: **posição y do nó = base no mundo − 100**, com o desenho deslocado +100.
- Para as abas, a base é a borda norte sólida da parede. Conta: com o jogador ao norte, a origem dele fica no máximo em base − 118; ao sul, no mínimo em base − 74. O valor −100 separa os dois casos.
- Efeito: ao encostar numa parede pelo norte, os pés somem atrás da aba (veja o personagem na amostra da fase 2).

## 5. Interface

- **Texto:** a fonte tem 11 unidades de pixel por corpo. Use só **22, 33, 44 e 66**, senão as letras saem com traços desiguais. Troque o tamanho 24 do tema por 22. Sem antisserrilhado (`antialiasing=0`, `hinting=0`, `subpixel_positioning=0` na importação).
- **Moldura:** `interface.moldura()`, com madeira escura, filete e cantoneiras de bronze. Exporte 24×24 px ampliada 3× e use em `StyleBoxTexture` com margens de 12.
- **HUD:** o título sai do painel e aparece só na mensagem de entrada, porque hoje o painel cobre o vaso. Os três ícones ficam num painel de 174×66. A mensagem e a dica acompanham a largura do texto.
- **Ícones:** 16×16 ampliados 3×. Resolvido: ícone com cor cheia **e** um visto verde no canto.
- **Botões:** pedra clara com texto escuro, 3 estados (normal, foco com filete dourado, pressionado 1 px abaixo). Mantenha as áreas e nomes dos nós.
- **Menu:** fundo novo de 384×216 gerado com `terreno.py`: corredor da masmorra, arco ao centro, duas tochas com luz e o personagem de costas. Título em 66 com sombra dura. A coluna de botões fica sobre um painel.
- **Vitória:** o mesmo arco com o portal verde aberto e o personagem de frente. **Derrota:** o corredor com as tochas apagadas e ambiente `Color(0.3, 0.34, 0.4)`.
- **Transição:** mantenha.

## 6. Integração técnica

### 6.1 Arquivos

```
arte/                    gerado; não editar à mão
  fase1/ fase2/          chao_*, parede_*, aba_*, agua, sol, mapa.json
  personagem.png  itens/  puzzles/  aderecos/  luz/  interface/
arte_original/           assets, sprite e maps antigos, com .gdignore
ferramentas/arte/        geradores (já com .gdignore na pasta ferramentas)
scripts/arte.gd          densidade e material sem luz
scripts/cenario.gd       monta chão, paredes, abas, oclusores, tochas e adereços
scripts/tocha_luz.gd     chama e tremulação
scripts/atmosfera.gd     ambiente, poeira, vaga-lumes, vinheta e efeitos reduzidos
scenes/cenario.tscn      instanciada nas duas fases
```

- `arte_original/` recebe por `git mv` tudo de `assets/`, `sprite/` e `maps/` que deixar de ser usado. **Nada do autor é apagado.** A fonte de `fonts/` fica onde está. Confira com `grep` que nenhuma cena ainda aponta para o arquivo antes de mover.
- `export_presets.cfg`: exclua `ferramentas/*, arte_original/*, docs/*, *.md, tests/*` e tire da lista os caminhos antigos. Em `include_filter`, `*.json`, e confira no pacote exportado que `mapa.json` está dentro.
- `.gitignore`: acrescente `__pycache__/`.

### 6.2 Densidade e filtro

- `rendering/textures/canvas_textures/default_texture_filter=0` (nearest) para o projeto todo.
- Importação: PNG sem perdas, sem mipmaps, sem `fix_alpha_border`.
- `arte.gd`, `static func ajustar(no: Node2D)`: define `global_scale = Vector2(5, 5)`, rotação global 0 e arredonda a posição global para múltiplo de 5 a partir do canto do mapa. É preciso porque `Level2` e os puzzles têm escala diferente em x e y (2,09386 e 2,10744).

### 6.3 Mudanças por script

| Arquivo | Mudança |
|---|---|
| Cena, nó do mapa | O `Sprite2D` continua, com a mesma posição e escala, `visible = false` e `texture = PlaceholderTexture2D` de tamanho 1536×1024. Ele vira só a referência de coordenadas: `camera_jogo.gd`, `paredes.gd` e o `_px` dos testes seguem sem mudar de conta |
| Cena da fase 1 | Remova `Passagens`: as aberturas agora saem do desenho |
| `camera_jogo.gd` | Arredondamento de 1.1. `offset` do tremor também em múltiplos de 1 px de tela |
| `paredes.gd` | Lê o JSON (2.2) |
| `Pickable.gd`, `seta.gd`, `Slot.gd` | Destaque por textura, sem escala; setas por quadro |
| `portal.gd` | Espiral de 4 quadros no arco no lugar da elipse. Mesmos sinais, `ativar()` e área |
| `puzzle_*.gd`, `peca_quebra_cabeca.gd` | Só texturas, molduras e marcas |
| `jogador.gd` | Nomes de animação, sombra em sprite, passos por quadro |
| `config.gd`, `configuracoes.gd` | Efeitos visuais |
| `hud.gd` | Mantenha a assinatura de `configurar(titulo, icones)` e `texto_mensagem()`: os testes usam |

### 6.4 Saves

O formato v2 não muda, nem as posições. Colisão, itens e slots são os mesmos. O único risco é alguém ter salvo onde agora há um adereço:
- Ao aplicar o estado, depois de um quadro de física, se o colisor dos pés estiver sobre algo da camada `MUNDO`, procure o ponto livre mais próximo em anéis de 20 unidades, até 400. Faça o mesmo com itens fora de slot, com círculo de raio 40.
- Não regrave o save por causa disso.

## 7. Etapas

Ao fim de cada etapa, rode os testes (6.1 do `PLANO.md`) e olhe as capturas. Não avance com erro.

| # | Etapa | Aceite |
|---|---|---|
| 1 | `gerar_tudo.py`, pasta `arte/`, filtros, `arte.gd` | Rodar duas vezes gera arquivos idênticos byte a byte; importa sem erro |
| 2 | Cenário: chão, paredes, água, arcos, `paredes.gd` por JSON | T5, T6 e T8 passam; colisão sobreposta ao desenho difere no máximo 5 unidades |
| 3 | Personagem e ordem em y | Capturas nas 4 direções, encostado em parede por norte e sul e atrás de um barril |
| 4 | Itens, pistas, setas, painel, slots e puzzles | T7, T9 e T10 passam; teste de contraste (1.3) e de peças distintas (3.3) |
| 5 | Adereços e saves | T5 de novo; save com jogador e item sobre um barril recarrega livre |
| 6 | Luz, ar e opção de efeitos | Captura igual em estilo à amostra; quadros/s anotado nos dois modos |
| 7 | Interface, menu e telas finais | T14 e T15 passam; nenhum texto cortado |
| 8 | Limpeza: `arte_original/`, exportação, README, `docs/tela_fase1.png` nova | `--export-pack` sem erro e abre; tudo passa |

### 7.1 Testes

- `tests/teste_fluxo.tscn` continua com **as 240 verificações passando**. Não afrouxe nenhuma.
- Acrescente **T17**: todo `Sprite2D` e `AnimatedSprite2D` visível do mundo tem escala global (5, 5) e rotação 0; toda tocha está sobre face; nenhum adereço viola 3.4; as nove peças são distintas; "Reduzidos" desliga sombras e partículas; o save sobre adereço recarrega livre.
- Em `tests/capturas.gd`, acrescente as câmeras das amostras: centro em (1722, -1701) na fase 1 e o início na fase 2.

### 7.2 Checklist visual

- [ ] Pixels do mesmo tamanho em mapa, personagem, itens, puzzles e molduras. Num recorte de 1152×648, pelo menos 97% dos blocos 3×3 são de uma cor só, fora de textos (no protótipo: 99%).
- [ ] Nenhuma emenda entre pedaços nem nas passagens da fase 1.
- [ ] Andando em diagonal, nada treme nem cintila.
- [ ] Em 2 segundos dá para apontar o jogador, os itens e a pista mais próxima, em qualquer captura.
- [ ] Vaso, cristal e tapeçaria: vermelho, amarelo e verde sem dúvida. Confira também em tons de cinza e com filtro de daltonismo; a dica por texto continua valendo.
- [ ] Os textos do mundo ficam legíveis e não caem sobre tocha, musgo ou hera.
- [ ] As passagens parecem passagens e as paredes parecem sólidas na visão de mapa.
- [ ] Sem padrão repetido visível numa tela.
- [ ] O HUD não cobre pista nem item com a câmera no canto do mapa.
- [ ] A cena continua agradável em "Reduzidos".

## 8. Limites da arte por código

**Faz bem:** pedra, tijolo, terra, madeira, sombras, variação sem repetição, consistência de paleta e densidade, objetos geométricos.

**Faz mal:**
- **Personagem expressivo.** Ele é limpo e legível, mas a caminhada é mecânica: não há antecipação, peso nem dobra de tecido. É o que mais ganharia com um artista.
- **Vegetação.** Arbustos e samambaias parecem carimbos quando muito próximos. Use no máximo 3 sementes por tipo e varie o tamanho.
- **Musgo e manchas.** Alguns têm silhueta arbitrária. Troque a semente (`sem`) se um ficar estranho; não tente resolver com mais ruído.
- **Composição e narrativa.** O código espalha, mas não conta história. Os adereços precisam ser postos à mão no JSON.
- **Ilustração.** O menu e a figura do quebra-cabeça dependem de composição manual e devem passar por 3 ou 4 revisões olhando o resultado.

Tudo é PNG comum: qualquer arquivo pode ser retocado à mão depois. Nesse caso, tire-o de `gerar_tudo.py`, senão será sobrescrito.

## 9. Riscos

| Risco | Cuidado |
|---|---|
| 4.4 não testado (luz, `UNSHADED`, `PlaceholderTexture2D`) | O dono abre uma vez no 4.4; use 4.3 se itens escurecerem |
| Sombras de luz pesarem em vídeo integrado | Modo Reduzidos; meça antes de ligar as 12 |
| Aba cobrir item no chão ao norte de uma parede | O item fica abaixo da aba. Se cobrir mais de um terço dele, suba o `z_index` do item, sem mover o item |
| Parede com `z_index` 0 e jogador 100: cabeça sobre a face | É o correto quando ele está ao sul |
| Diferença de até 5 unidades entre desenho e colisão | Não perceptível: é 1 pixel de arte |

## 10. Desvios

Onde a execução saiu do que está escrito acima, e por quê.

**Personagem**
- Caminhada com 8 quadros (e não 6), com balanço do corpo, contato e passagem. Quadros de 32x58 para todas as linhas, para os braços aparecerem na pose de carregar. O passo soa nos quadros 0 e 4.

**Cenário e adereços**
- Vegetação com mais variantes (8 samambaias, 10 arbustos), espelhamento e nenhum vizinho igual, no lugar das "3 sementes por tipo" da seção 8.
- Musgo nasce de juntas, cantos e umidade (perto de água e poças).
- As posições de adereços e plantas mudaram em relação à amostra: várias ficavam sobre parede, sobre um ponto de teste ou coladas em item. O gerador agora recusa essas posições.
- O vaso ficou em 26x50, só em tons escuros e médios de vermelho. Para passar no teste de contraste sem mudar o critério, o chão sob ele ganhou uma roda de lajes claras.
- A geração final é `ferramentas/arte/gerar_tudo.py`; o `amostra.py` passou a gravar em `tests/saida/amostras`, para não sobrescrever as amostras aprovadas.

**Puzzles**
- O quebra-cabeça não segue a tabela de 3.3: é uma só paisagem que atravessa as nove peças, do dia à noite, para a posição poder ser deduzida. A menor diferença entre duas peças caiu de 79% para 63% (mínimo: 45%).
- A peça certa ganha só um selo no canto. Resolvido, as peças dão lugar a um sprite único, sem emendas, com borda verde por fora.
- Os botões das cores mostram 1, 2 e 3 (as teclas do jogo), e não A, B e C como na amostra.

**Luz e ar**
- Energias menores na fase 2, que já é clara: jogador 0,16, portal 0,45. Cristal 0,2.
- Braseiros com 35% da energia de uma tocha.
- São 42 vaga-lumes (3 em cada um dos 14 pontos), sem halo aditivo próprio. A poeira segue a câmera, como previsto.

**Interface e código**
- `hud.configurar(titulo, fase)` recebe o número da fase no lugar da lista de ícones.
- A fonte do tema usa uma `FontVariation` sem ligaduras: sem antisserrilhado, o "fi" de "Configurações" saía borrado.
- Os textos do mundo da fase 1 não recebem a luz ambiente e são creme com contorno escuro.
- "Ache as três formas..." usa uma variação um pixel mais estreita da fonte, em três linhas, para caber na face da parede; a última linha encosta no topo do painel.
- "Copie o gabarito" saiu do alto da parede e foi para o piso, abaixo das três setas redondas.
- Com um painel aberto no menu, o fundo troca para uma versão centralizada, sem a coluna de madeira (`menu_painel_fundo.png`).
- `scenes/tocha.tscn`, que nenhuma cena usava e era a única que apontava para `sprite/torch.png`, foi junto para `arte_original/`.
- `project.godot`: só as duas chaves de renderização. O arquivo já estava regravado pelo editor 4.8 antes desta execução (entre outras coisas, `config/features` diz "Forward Plus"); isso não foi mexido.

**Saves**
- Jogador e item solto só são deslocados quando tocam um adereço. Parede não conta, para não mudar posições que já valiam no jogo antigo.

**Medições** (`tests/desempenho.tscn`: janela 1920x1080, sem vsync, 600 quadros após 90 de aquecimento, GTX 1650, Godot 4.8). Tempo médio por quadro:

| | Completos, jogo / mapa | Reduzidos, jogo / mapa |
|---|---|---|
| Fase 1 | 3,18 / 3,51 ms | 2,83 / 2,99 ms |
| Fase 2 | 2,85 / 3,15 ms | 2,60 / 2,87 ms |

Vídeo integrado e Godot 4.4 não foram testados.

**Pendências**
- Blocos 3x3 de uma cor só, na checagem de 7.2: entre 98% e 99% em "Reduzidos", mas 94% a 97% em "Completos" (meta: 97%).
- Com a câmera em certas posições, o relógio e as mensagens do HUD ainda podem cobrir textos do mundo no alto da tela.
