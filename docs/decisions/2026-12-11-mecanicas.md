# Mecânicas e escopo do protótipo — decisões

Registro das respostas da equipe aos itens [PERGUNTAR] do `docs/PLANO.md`.

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Escopo | Protótipo que os outros devs vão modificar | Protótipo cria a base; equipe troca arte, sons e fases | — |
| Dimensão / linguagem | 2D, GDScript | Godot 4.7.2, time conhece GDScript | — |
| Jogadores | Co-op local, 2 no mesmo teclado | Decisão da equipe | — |
| Matuto na lama | Afunda e morre | Torna "levar nas costas" obrigatório para atravessar lama | playtest achar punitivo demais |
| Capivara na água levando o matuto | ~~Os dois morrem na hora~~ → ela afunda devagar (70 px/s); os dois morrem só quando o matuto fica todo submerso (revisto em 2026-12-12, ver abaixo) | Escolha da equipe | playtest |
| Pular na cabeça de inimigo | Não mata. Só o facão mata | Matuto é o único que enfrenta inimigos | — |
| P1 / P2 | Matuto = P1 (A/D andar, W pular/escalar, S descer, F pegar/arremessar, G facão). Capivara = P2 (setas andar/pular/mergulhar, K ação) | Proposta do plano aceita | equipe quiser reatribuir no Input Map |
| Pegar vs. montar na capivara | Matuto **pula e cai em cima** dela = monta. F ao lado dela = pega para arremessar | Sem tecla extra, sem conflito no F | — |
| Nome do jogo | **CapyQuest** | Escolha da equipe | — |
| Assets provisórios | Kenney "New Platformer Pack" (CC0). Combinar com a equipe antes de baixar | Vetor/cartoon combina com a arte desenhada | artista entregar a arte final |
| Plataforma de entrega | **Só Windows** | Escolha da equipe | regras da jam exigirem Web |
| Renderer | Compatibility (OpenGL) | Decisão técnica: roda em PCs fracos dos jurados; 2D não precisa de Forward+ | — |
| Resolução | 1920×1080, stretch `canvas_items`, aspect `expand` | Arte vetorial escala bem | — |

## Parte A (movimento e câmera)

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Feel | Estilo Fireboy & Watergirl: subida em 0,45 s (matuto), queda 1,3× a subida, embalo de 0,12 s para acelerar | Escolha da equipe | playtest |
| Tile | 64 px. Matuto 2 tiles de altura, capivara 1×1,5, túnel 1 tile | Recomendado, aceito | — |
| Pulos | Matuto 4 tiles, capivara 2 tiles (medidos no teste: 4,00 e 2,00) | Recomendado, aceito | — |
| Velocidade | Iguais: 384 px/s (6 tiles/s) | Recomendado, aceito | — |
| Colisão entre os dois | Atravessam de lado; costas da capivara = plataforma só por cima (camada 12 "costas") | Recomendado, aceito | — |
| Puxo da câmera | Puxa quem está **mais à esquerda** (sentido da fase), 60 px/s, a partir de 70% da tela; paredes em 95% | Decisão técnica a partir de "A + B" | equipe quiser puxar sempre em direção ao parceiro |
| Camadas novas | 11 "bordas_camera", 12 "costas" | Necessário para as paredes da câmera e para montar | — |

## Open / deferred
- Final do jogo: decidir depois que o level designer fizer as fases.
- Prazo exato da jam (UTC e local) e regra de assets de terceiros: confirmar com a organização → `JAM.md`.

## Parte B (terrenos, costas, arremesso e peças)

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Facão / escalar | Facão entra agora. Escalar e cipó ficam para depois | Escolha da equipe | — |
| Capivara com o matuto nas costas | Anda a 70% e **não pula** | Escolha da equipe | playtest |
| Matuto montado | Pode usar o facão e pegar coisas. Se estiver segurando algo, a capivara **não anda** | Escolha da equipe | — |
| Matuto segurando algo | Anda e pula normal | Escolha da equipe | — |
| Alcance do arremesso | 6 tiles no chão; ~8 tiles arremessando no topo do pulo (medidos: 6,0 e 7,8) | Escolha da equipe | playtest |
| Capivara arremessada | Voa sem controle até cair no chão (mínimo 0,5 s) ou entrar na água | Interpretação técnica de "projétil por ~0,5 s": soltar o controle no ar no meio do arco ficava estranho | equipe quiser controle no ar depois de 0,5 s |
| Fôlego da capivara | 30 s embaixo d'água; barrinha pequena acima dela; acaba = morre | Escolha da equipe | — |
| Caixa na água | Boia (como o tronco) | Escolha da equipe | — |
| Pedra na água | Volta para onde estava | Escolha da equipe | — |
| Objetos | `CharacterBody2D` empurrado por código, não `RigidBody2D` | Decisão técnica: comportamento previsível para puzzle, sem caixa girando ou quicando | — |
| Botão ↔ porteira | Ligados pelo `id` via barramento `Eventos` | Decisão técnica: o level designer só escreve o mesmo `id` nos dois | — |
| Valores padrão (ajustáveis no Inspector) | Empurrar 192 px/s (50%); nado 75%; fôlego recarrega 10 s por segundo fora d'água; facão funciona segurando algo | Decisão técnica sem pergunta | playtest |

## Parte C (inimigos, cactos e fases de teste)

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Cobra | Patrulha a 4 tiles/s; vê até 5 tiles à frente; para, prepara 2 s e pula até onde o personagem está no fim do preparo (máx. 5 tiles, arco de 1,5 tile) | Escolha da equipe (2 s = animação de parar, preparar e pular) | animação final tiver outra duração |
| Carcará | ~~Paira parado e volta para a altura de origem~~ → atravessa a tela uma vez (revisto em 2026-12-12, ver abaixo); a mira continua travada onde o personagem estava | Escolha da equipe | playtest |
| O que mata inimigo | Facão e pedra arremessada (enquanto está no ar) | Escolha da equipe | — |
| Terreno | TileMapLayer com o Kenney "New Platformer Pack" (CC0), baixado pela equipe | Escolha da equipe | artista entregar o tileset |
| Escorpião | 1,5 tiles/s, só vai e volta | Plano | — |
| Cacto atirador | Espinho a 5 tiles/s, a cada 2 s, alcance 10 tiles, na altura de 40 px (acerta os dois); objetos seguram o espinho | Decisão técnica, ajustável no Inspector | playtest |
| Facão | Alcance 1 tile à frente, do pé até acima da cabeça | Antes não pegava inimigo baixo | — |
| Túnel na teste_01 | Não entrou: o túnel já aparece na teste_02 e na teste_03, e o chão plano da teste_01 é usado pelos testes de movimento | Decisão técnica | — |
| Estilo do terreno | Areia (`terrain_sand_*`) do pack Kenney, TileMapLayer com terreno automático (combina pelos lados) | Escolha da equipe: combina com o sertão | artista entregar o tileset |

## Ajustes depois da B2 (2026-12-12)

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Porteira fechando em cima de alguém | Esmaga e mata. Quem está na fresta ou encostado do lado não morre | Escolha da equipe: antes dava para sair antes da porta fechar e nada acontecia | playtest |
| Animação de morte | Pisca vermelho/branco 0,5 s e some numa fumaça; a fase reinicia 1 s depois da morte (era 0,5 s) | Escolha da equipe (provisória até a arte) | artista entregar a animação |
| Matuto encosta na capivara nadando | A capivara afunda devagar com ele nas costas; dá tempo de pular fora | Escolha da equipe: encostar sem querer matava os dois na hora | playtest |
| Carcará | Atravessa a tela uma vez no sentido de `direcao`; em cima de alguém para, avisa 0,4 s (sobe e pisca) e mergulha; acertando ou errando sobe quase na vertical e segue até sair da tela, sem atacar de novo | Escolha da equipe: parado parecia bugado e o mergulho sem aviso era injusto | playtest |
| Animações | Encaixe pronto: `AnimatedSprite2D` "Animacao" dentro do Visual, animações com o nome do estado. Arte da artista; pacotes CC0 só como opção | Escolha da equipe | — |

## Cenário parallax (2026-12-12)

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Horário por fase | Fase 1 manhã com nuvens (sertão), fase 2 pôr do sol alaranjado, fase 3 noite estrelada | Pedido da equipe | level designer montar as fases finais |
| Desenho | Silhuetas desenhadas em código (`cenario/`), cores por horário | Escolha da equipe: sem download, combina com o estilo atual, trocável por imagem depois | artista entregar os fundos |
| Camadas | 7: céu, nuvens, serra longe, bichos, morros, vegetação e uma na frente do jogo (só abaixo da linha do chão, para não tapar quem joga) | Escolha da equipe: 5 ou mais | playtest achar a frente confusa |
| Elementos vivos | Bichos no céu (asa-branca, urubu, morcego), catavento girando e casinha com fumaça, vegetação ao vento com poeira, céu animado (nuvens, sol descendo, estrelas, estrela cadente, vaga-lumes) | Escolha da equipe | — |
| Luz da fase | `CanvasModulate` tinge terreno e personagens com a luz do horário; o fundo compensa a tinta para sair na cor certa | Decisão técnica: sem isso a noite ficava com terreno de dia | playtest achar escuro demais |
| Texto de ajuda das fases | Claro com contorno escuro | Decisão técnica: o texto escuro sumia no céu da noite | — |

## Melhorias sem decisão de design (2026-12-12, madrugada)

Feitas na branch `melhorias` para a equipe revisar. Tudo segue o plano ou corrige problema técnico; o que for gosto pode ser trocado sem mexer no resto.

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Controle (gamepad) | Controle 1 = matuto, controle 2 = capivara. Direcional ou alavanca esquerda andam, A pula, B pega/arremessa (P1) ou ação (P2), X facão, Start pausa, Back reinicia | Plano 2.9 ("suporte opcional a 2 controles"); botões no padrão de plataforma | playtest com controle |
| Proporção da tela | `stretch/aspect = keep_height`: a altura do mundo é sempre 1080 px; telas mais largas que 16:9 mostram mais para os lados; mais estreitas (4:3, 16:10) ganham faixas pretas em cima e embaixo | Decisão técnica: com `expand`, janela alta mostrava uma faixa vazia embaixo do chão | fase alta precisar de mais espaço vertical |
| Menus | Menu inicial (Jogar, Controles, Créditos, Sair), pausa (Continuar, Reiniciar, Controles, Menu inicial), "Fase X" ao começar a fase, Esc no fim volta ao menu | Plano 2.8; Créditos e Controles na pausa foram acrescentados por serem úteis na jam (fáceis de tirar) | equipe revisar os textos |
| Fundo do menu | O cenário de pôr do sol com a câmera passeando devagar | Reaproveita o cenário, sem arte nova | artista entregar uma tela de título |
| Tabela de controles | Gerada do Input Map | Decisão técnica: não fica desatualizada se alguém trocar uma tecla | — |
| Sons | Efeitos provisórios gerados em código (pulo, morte, facão, arremesso, pegar, golpe, espinho, água, botão, porteira, chegada, menus); sem música | O jogo estava mudo; não precisa baixar nada. Música fica para a equipe | sons da equipe ou de pacote CC0 chegarem |


## Visual dos menus (2026-12-12)

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Estilo | Só no estilo do jogo: texto a grafite sobre o cenário, sem caixas, placas, caderno ou lápis na tela; letras tremendo a 12 quadros/s e risco embaixo do item escolhido (antes: tábuas de madeira e placas penduradas) | Pedido da equipe: o jogo é desenhado a lápis e os menus têm que combinar sem mostrar objetos de desenho | artista entregar arte própria |
| Fonte | Gochi Hand (letra de forma manuscrita), em todos os textos dos menus (antes: Lacquer) | Escolhida pela equipe entre quatro manuscritas, vendo exemplos | — |
| Subtítulo da logo | "Matuto & Capivara" | Nome dos dois personagens; sem decisão da equipe | equipe escolher outro |
| Configurações | Volume da música, volume dos efeitos e tela cheia, salvos entre partidas | O básico de uma jam; sem idioma nem dificuldade | equipe pedir mais opções |
| Nome do P1 | Matuto (antes Caboclo), em tudo: jogo, cenas, código e docs | Escolha da equipe: caboclo remete a indígena; matuto é o homem simples do interior, que se veste como o personagem | — |

## Animações e efeitos (2026-12-12)

A equipe deu liberdade total nesta parte (sem resposta às perguntas).

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Animação | Bonecos desenhados e animados por código, com contorno escuro (estilo dos menus) | Pasta da arte da equipe vazia; dá movimento de verdade sem esperar sprites | artista entregar sprites (o encaixe `Visual/Animacao` continua valendo) |
| Molejo | Estica no pulo, achata na queda, inclina correndo; vale também para os sprites | Sensação de peso, independente da arte | ficar exagerado em playtest |
| Visual dos personagens | Matuto com gibão e chapéu de couro com meia-lua e estrela, bigode; capivara de olhar sonolento que mastiga; cascavel com chocalho; escorpião amarelo; carcará de boné preto | Referências do sertão, sem copiar personagem existente | artista definir o visual |
| Partículas | Poeira, respingos, bolhas, pedaços, penas, faíscas | Retorno visual de cada ação | pesar na Web |
| Pós-processamento | Cor e vinheta por horário, papel, moldura de lápis, grão a 12 quadros/s; aberração e clarão nos golpes. Sem ondulação de calor (deformava os bonecos e não combina com a noite). Raios de luz a traço ficam no céu, atrás do cenário, e não no pós-processamento (por cima de tudo eles atravessavam montanhas e casas) | Mais detalhe na fase sem estragar o desenho | equipe achar forte demais |
| Impacto | Tremor, congelada curta e clarão ao matar ou morrer | Golpe com peso | atrapalhar a leitura do jogo |
| Acessibilidade | Opção "Tremor e distorção" nas Configurações | Quem enjoa com tremor e ondulação desliga | — |

