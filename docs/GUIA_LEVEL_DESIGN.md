# Guia de level design — CapyQuest

Como montar uma fase com as peças prontas. Tudo é arrastar a cena de `res://pecas/` para a fase e mudar os valores no Inspector. As peças com tamanho em tiles se redesenham no editor.

## Medidas

- **1 tile = 64 px.** Chão das fases de teste em y = 896.
- A fase vai da **esquerda para a direita**. A câmera segue o meio dos dois jogadores.
- Dica: deixe meio tile de folga nos pulos do caminho obrigatório.

| | Caboclo | Capivara |
|---|---|---|
| Altura | 2 tiles | 1 tile (cabe em túnel) |
| Pulo | 4 tiles | 2 tiles |
| Pulo com o caboclo nas costas | — | **não pula** |
| Velocidade | 6 tiles/s | 6 tiles/s (4,2 com o caboclo nas costas) |
| Água funda | morre | nada, mergulha (↓), 30 s de fôlego |
| Água funda com o caboclo nas costas | — | afunda devagar; dá tempo de o caboclo pular fora. Se ele ficar todo submerso, os dois morrem |
| Lama | afunda e morre | anda normal |
| Túnel | não cabe | passa |
| Empurrar caixa/tronco | não | sim (3 tiles/s) |
| Arremesso (pedra ou capivara) | 6 tiles no chão, ~8 no topo do pulo | — |
| Mata inimigo | facão (G) e pedra arremessada | não mata |

## Montando uma fase

1. Crie a cena com raiz `Node2D` e script `res://fases/fase.gd` (copie `fases/teste_02.tscn` para começar).
2. Terreno: o nó **Terreno** é um `TileMapLayer` com o tileset `arte/tilesets/terreno_areia.tres` (areia do pack Kenney, com colisão). Para pintar: selecione o nó, abra o painel **TileMap** embaixo, aba **Terrenos**, escolha **Areia** e pinte (a ferramenta de retângulo é a mais rápida). Bordas e cantos se ajustam sozinhos. Botão direito apaga.
   - `pecas/bloco_terreno.tscn` ainda existe para rascunho rápido, mas a fase final deve usar o TileMap.
3. Coloque `pecas/inicio.tscn` no começo. Mova os marcadores **Caboclo** e **Capivara** (são os pés de cada um).
4. Coloque `pecas/chegada.tscn` no fim. A fase só termina com **os dois** dentro.
5. Ponha as instâncias de `caboclo.tscn`, `capivara.tscn` e uma `Camera2D` com `camera/camera_dupla.gd`. Ajuste `limit_right` da câmera para o fim da fase.
6. Adicione a fase na lista `fases` de `autoload/game_manager.gd`, na ordem.
7. (Opcional) Preencha `nome` no Inspector da raiz: aparece embaixo de "Fase X" quando a fase começa.
8. Arraste `cenario/cenario.tscn` para dentro e escolha o horário (veja "Cenário" abaixo).
9. Se aparecer um triângulo amarelo na raiz da fase, passe o mouse nele: ele diz o que falta (personagem, câmera, início, chegada, cenário, ou a chegada depois do limite da câmera).

## Peças

| Peça | Para que serve | Parâmetros |
|---|---|---|
| `agua_funda.tscn` | Caboclo morre; capivara nada. Caixa e tronco boiam | `tamanho_tiles`, `cor`. A origem é o canto de cima à esquerda (superfície) |
| `lama.tscn` | Caboclo afunda; capivara anda por cima. Use um bloco embaixo como fundo | `tamanho_tiles`, `cor` |
| `tunel.tscn` | Teto baixo: só a capivara passa. Dá para usar como morro (caboclo pula por cima) | `comprimento_tiles`, `espessura_tiles` (altura do teto). A origem é o canto de cima à esquerda do teto; a passagem fica 1 tile abaixo dele |
| `caixa.tscn` | Só a capivara empurra. Caboclo sobe em cima. Boia | — |
| `tronco.tscn` | Empurrável, boia: vira ponte na água | — |
| `pedra_leve.tscn` | O caboclo pega (F) e arremessa. Aperta botão. Na água volta ao lugar | — |
| `botao.tscn` | Apertado por qualquer jogador, caixa, tronco ou pedra | `id`; `fica_apertado` (ligado = abre uma vez e fica; desligado = só enquanto tem algo em cima) |
| `porteira.tscn` | Abre (sobe a própria altura) quando um botão com o mesmo `id` é apertado. Ao fechar, **esmaga quem estiver embaixo** (quem está na fresta ou encostado do lado não morre) | `id`, `tamanho_tiles`, `tempo_movimento` |
| `plataforma_corda.tscn` | O facão corta a corda. **TOMBAR**: ponte levadiça em pé na beira do vão, tomba e vira ponte. **CAIR**: plataforma pendurada que cai até bater em algo | `modo`, `comprimento_tiles`, `tomba_para_direita`, `posicao_plataforma` (CAIR). A corda precisa passar na altura do peito do caboclo |
| `mato.tscn` | Barreira que o facão corta | `tamanho_tiles` |
| `inicio.tscn` / `chegada.tscn` | Ponto A e ponto B | `chegada`: `tamanho_tiles` |

## Inimigos e perigos (`res://inimigos/`)

Encostar em qualquer um = morte e a fase reinicia. Pular na cabeça **não** mata. Inimigos andam pelo chão e viram na parede e na beira da plataforma: use degraus de 1 tile para prender a patrulha num trecho.

| Inimigo | Comportamento | Morre com | Parâmetros |
|---|---|---|---|
| `escorpiao/escorpiao.tscn` | Vai e volta devagar (1,5 tiles/s). Baixinho: cabe no túnel (perigo para a capivara) | facão, pedra | `direcao`, `velocidade_patrulha` |
| `cobra/cobra.tscn` | Patrulha a 4 tiles/s. Vê um personagem até 5 tiles **à frente** (não vê atrás nem atrás de parede), para, prepara o bote por 2 s e pula até onde ele está nesse momento (no máximo 5 tiles). Quem sai do lugar escapa | facão, pedra | `direcao`, `visao_tiles`, `tempo_preparo`, `bote_max_tiles`, `bote_altura_tiles` |
| `carcara/carcara.tscn` | Atravessa a tela **uma vez**, voando reto no sentido de `direcao`. Ao passar em cima de alguém (1 tile para cada lado, até 8 abaixo), para, avisa (sobe e pisca 0,4 s) e mergulha onde a pessoa estava. Acertando ou errando, sobe e segue em frente até sair da tela; não ataca de novo. Coloque fora da tela, do lado de onde ele vem | facão, pedra | `direcao`, `distancia_ativar_tiles`, `velocidade_voo`, `faixa_tiles`, `alcance_baixo_tiles`, `tempo_aviso`, `velocidade_mergulho`. Origem no centro do pássaro |
| `cacto/cacto_obstaculo.tscn` | Parado. Não morre | nada | `tamanho_tiles` |
| `cacto/cacto_atirador.tscn` | Dispara espinhos de tempos em tempos. Espinhos param na parede e em **objetos** (uma caixa na frente protege) | facão, pedra | `altura_tiles`, `atira_esquerda/direita/cima`, `intervalo`, `atraso_inicial` (para dessincronizar), `alcance_tiles`, `altura_tiro` (40 acerta os dois; acima de 70 só o caboclo) |

O caboclo alcança com o facão 1 tile à frente, do pé até acima da cabeça.

Uma porteira pode ter vários botões com o mesmo `id`: ela abre se qualquer um estiver apertado.

## Ideias de puzzle com as peças

- **Escorpião no túnel**: a capivara precisa esperar ele sair, ou o caboclo mata na boca do túnel.
- **Caixa como escudo**: a capivara empurra a caixa na frente do cacto atirador.
- **Pedra no inimigo**: o caboclo mata de longe o carcará ou a cobra arremessando a pedra.

- **Lama**: o caboclo só atravessa nas costas da capivara.
- **Porteira com fresta**: deixe 1 tile livre embaixo da porteira. A capivara passa e segura o botão do outro lado.
- **Poço + tronco**: a capivara empurra o tronco na água e o caboclo atravessa em cima.
- **Botão alto**: o caboclo arremessa a pedra (ou a capivara) num botão que nenhum dos dois alcança.
- **Montado com pedra**: a capivara trava se o caboclo estiver segurando algo — obriga a soltar antes de andar.

## Cenário (fundo parallax)

Arraste `cenario/cenario.tscn` para dentro da fase (um por fase) e escolha no Inspector:

| Propriedade | O que faz |
|---|---|
| `tema` | `MANHA` (céu azul, nuvens, asa-branca), `POR_DO_SOL` (sol laranja descendo, urubus) ou `NOITE` (lua, estrelas piscando, estrela cadente, morcegos, vaga-lumes) |
| `tingir_fase` | Tinge a fase inteira com a luz do horário (noite azulada, pôr do sol alaranjado). No editor não tinge |
| `semente` | Muda o sorteio das serras, plantas e bichos |

Camadas, de trás para frente: céu, nuvens, serra longe, bichos, morros (casinha com fumaça e catavento), vegetação (mandacaru, xique-xique, mato e arbustos balançando, poeira ou vaga-lumes) e uma camada **na frente** do jogo com mato escuro, sempre abaixo da linha do chão (y 900). O desenho repete a cada 2560 px: serve para fase de qualquer tamanho. O chão das fases fica em y 900; buracos mostram a vegetação do fundo.

Para trocar pela arte da artista: em cada camada (um `Parallax2D`), troque o desenho por um `Sprite2D` com a imagem de 2560 px de largura e mantenha a escala da camada.

## Arte animada

Enquanto a arte final não chega, personagens e inimigos usam desenhos provisórios. Para trocar:

1. Abra a cena (ex.: `personagens/capivara/capivara.tscn`).
2. Dentro do nó **Visual**, crie um `AnimatedSprite2D` chamado **`Animacao`** e dê a ele um `SpriteFrames`.
3. Crie as animações com os nomes abaixo. Desenhe olhando para a **direita**: o jogo espelha sozinho.
4. Com o `Animacao` presente, os desenhos provisórios somem. Animação que faltar é ignorada: dá para entregar aos poucos.

| Quem | Animações (nome exato) |
|---|---|
| Caboclo e capivara | `parado`, `andando`, `pulando`, `caindo`, `morto` |
| Só o caboclo | `afundando` (lama); `facao` e `arremesso` (curtas, **sem loop**: tocam por cima e voltam para a do estado) |
| Só a capivara | `nadando`, `carregada`, `arremessada` |
| Escorpião | `andando` |
| Cobra | `andando`, `preparando` (os 2 s antes do bote), `bote`, `parado` |
| Carcará | `voando`, `aviso`, `mergulho` |

Ao morrer, o personagem pisca e some numa fumaça (`efeitos/fumaca.gd`); a fase reinicia 1 s depois.

## Fases de teste

| Fase | O que ensina |
|---|---|
| `fases/teste_01.tscn` | Andar, pulo alto x baixo, buraco, montar nas costas, chegada |
| `fases/teste_02.tscn` | Lama, porteira com fresta, túnel, água e tronco, pedra no botão alto, mato, ponte levadiça, plataforma que cai |
| `fases/teste_03.tscn` | Escorpião, escorpião no túnel, cobra, carcará, cacto obstáculo, cacto atirador com caixa |

## Menus

O jogo abre no menu inicial (`ui/menu_principal.tscn`): Jogar, Controles, Créditos e Sair (Sair some na versão Web). Esc ou Start abre a pausa: Continuar, Reiniciar a fase, Controles e Menu inicial. A tabela de controles sai do Input Map: trocou uma tecla em Projeto > Configurações > Mapa de Entrada, a tabela já mostra a nova. O texto dos créditos fica no nó `PainelCreditos/Coluna/Texto` do menu inicial. Cores e bordas dos botões ficam em `ui/tema.tres`.

## Sons

Os sons de agora são provisórios, gerados em código (`audio/sons_provisorios.gd`), sem arquivo nenhum. Cada som tem um nome (`pulo`, `facao`, `agua`, `porteira`...; a lista está no topo do arquivo). Para trocar por um som de verdade, mude a linha do nome em `registrar_todos()` para `Audio.registrar_sfx(&"pulo", preload("res://audio/equipe/pulo.ogg"))`. Quem toca cada som não muda. O teste `res://testes/teste_sons.tscn` avisa se algum som tocado pelo código ficou sem registro.

## Testar

- Abra a fase e aperte F6. R reinicia.
- Todos os testes automáticos de uma vez (PowerShell, na pasta do projeto): `powershell -ExecutionPolicy Bypass -File testes\rodar_testes.ps1`. Acha o Godot na Área de Trabalho sozinho; se não achar, passe `-Godot "caminho\Godot_v4.7.2-stable_win64_console.exe"`.
- Teste automático das peças: `Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_parte_b.tscn` (sai com 0 se tudo passou).
- Inimigos: `res://testes/teste_parte_c.tscn`.
- Toda fase da lista do GameManager abre, começa com os dois no chão e ninguém morre parado: `res://testes/teste_fases.tscn`. Rode depois de criar ou mexer numa fase.
- Menus e pausa: `res://testes/teste_menus.tscn`. Controles: `res://testes/teste_controles.tscn`. Cenário: `res://testes/teste_cenario.tscn`.
