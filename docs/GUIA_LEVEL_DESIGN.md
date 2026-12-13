# Guia de level design — CapyQuest

Como montar uma fase com as peças prontas. Tudo é arrastar a cena de `res://pecas/` para a fase e mudar os valores no Inspector. As peças com tamanho em tiles se redesenham no editor.

## Medidas

- **1 tile = 64 px.** Chão das fases de teste em y = 896.
- A fase vai da **esquerda para a direita**. A câmera segue o meio dos dois jogadores.
- Dica: deixe meio tile de folga nos pulos do caminho obrigatório.

| | Matuto | Capivara |
|---|---|---|
| Altura | 2 tiles | 1 tile (cabe em túnel) |
| Abaixado (segurando ↓ / S no chão) | ~1,2 tile; não anda nem pula | ~0,7 tile |
| Pulo | 4 tiles | 2 tiles |
| Pulo com o matuto nas costas | — | **não pula** |
| Velocidade | 6 tiles/s | 6 tiles/s (4,2 com o matuto nas costas) |
| Água funda | morre | nada, mergulha (↓), 30 s de fôlego |
| Água funda com o matuto nas costas | — | afunda devagar; dá tempo de o matuto pular fora. Se ele ficar todo submerso, os dois morrem |
| Lama | afunda e morre | anda normal |
| Túnel | não cabe | passa |
| Empurrar caixa/tronco | não | sim (3 tiles/s) |
| Arremesso (pedra ou capivara) | 6 tiles no chão, ~8 no topo do pulo | — |
| Mata inimigo | facão (G) e pedra arremessada | não mata |

## Montando uma fase

1. Crie a cena com raiz `Node2D` e script `res://fases/fase.gd` (copie `fases/teste_02.tscn` para começar).
2. Terreno: o nó **Terreno** é um `TileMapLayer` com o tileset `arte/tilesets/terreno_sertao.tres` (terreno a lápis do sertão, com colisão e autotile). Para pintar: selecione o nó, abra o painel **TileMap** embaixo, aba **Terrenos**, escolha **Terra do Sertão** e pinte (a ferramenta de retângulo é a mais rápida). Bordas e cantos se ajustam sozinhos. Há também blocos de pedra, plataformas de madeira de cerca e detalhes decorativos (mandacaru, xique-xique, cerca, capim). Botão direito apaga.
   - `pecas/bloco_terreno.tscn` ainda existe para rascunho rápido, mas a fase final deve usar o TileMap.
3. Coloque `pecas/inicio.tscn` no começo. Mova os marcadores **Matuto** e **Capivara** (são os pés de cada um).
4. Coloque `pecas/chegada.tscn` no fim. A fase só termina com **os dois** dentro.
5. Ponha as instâncias de `matuto.tscn`, `capivara.tscn` e uma `Camera2D` com `camera/camera_dupla.gd`. Ajuste `limit_right` da câmera para o fim da fase.
6. Adicione a fase na lista `fases` de `autoload/game_manager.gd`, na ordem.
7. (Opcional) Preencha `nome` no Inspector da raiz: aparece embaixo de "Fase X" quando a fase começa.
8. Arraste `cenario/cenario.tscn` para dentro e escolha o horário (veja "Cenário" abaixo).
9. Se aparecer um triângulo amarelo na raiz da fase, passe o mouse nele: ele diz o que falta (personagem, câmera, início, chegada, cenário, ou a chegada depois do limite da câmera).

## Peças

| Peça | Para que serve | Parâmetros |
|---|---|---|
| `agua_funda.tscn` | Matuto morre; capivara nada. Caixa e tronco boiam | `tamanho_tiles`, `cor`. A origem é o canto de cima à esquerda (superfície) |
| `lama.tscn` | Matuto afunda; capivara anda por cima. Use um bloco embaixo como fundo | `tamanho_tiles`, `cor` |
| `tunel.tscn` | Teto baixo: só a capivara passa. Dá para usar como morro (matuto pula por cima) | `comprimento_tiles`, `espessura_tiles` (altura do teto). A origem é o canto de cima à esquerda do teto; a passagem fica 1 tile abaixo dele |
| `caixa.tscn` | Só a capivara empurra. Matuto sobe em cima. Boia | — |
| `tronco.tscn` | Empurrável, boia: vira ponte na água | — |
| `pedra_leve.tscn` | O matuto pega (F) e arremessa. Aperta botão. Na água volta ao lugar | — |
| `botao.tscn` | Apertado por qualquer jogador, caixa, tronco ou pedra | `id`; `fica_apertado` (ligado = abre uma vez e fica; desligado = só enquanto tem algo em cima) |
| `porteira.tscn` | Abre (sobe a própria altura) quando um botão com o mesmo `id` é apertado. Ao fechar, **esmaga quem estiver embaixo** (quem está na fresta ou encostado do lado não morre) | `id`, `tamanho_tiles`, `tempo_movimento` |
| `plataforma_corda.tscn` | O facão corta a corda. **TOMBAR**: ponte levadiça em pé na beira do vão, tomba e vira ponte. **CAIR**: plataforma pendurada que cai até bater em algo | `modo`, `comprimento_tiles`, `tomba_para_direita`, `posicao_plataforma` (CAIR). A corda precisa passar na altura do peito do matuto |
| `mato.tscn` | Barreira que o facão corta | `tamanho_tiles` |
| `bloco_dica.tscn` | Plaquinha com "?" a lápis: abre uma caixinha de dica quando um jogador encosta e fecha ao se afastar | `texto` (aceita `{p1_andar}`, `{p1_cima}`, `{p1_acao}`, `{p1_ataque}`, `{p2_andar}`, `{p2_cima}`, `{p2_baixo}`, `{reiniciar}` — troca automaticamente pela tecla ou botão do controle), `largura_caixa` |
| `inicio.tscn` / `chegada.tscn` | Ponto A e ponto B | `chegada`: `tamanho_tiles` |

## Inimigos e perigos (`res://inimigos/`)

Encostar em qualquer um = morte e a fase reinicia. Pular na cabeça **não** mata. Inimigos andam pelo chão e viram na parede e na beira da plataforma: use degraus de 1 tile para prender a patrulha num trecho.

| Inimigo | Comportamento | Morre com | Parâmetros |
|---|---|---|---|
| `escorpiao/escorpiao.tscn` | Vai e volta devagar (1,5 tiles/s). Baixinho: cabe no túnel (perigo para a capivara) | facão, pedra | `direcao`, `velocidade_patrulha` |
| `cobra/cobra.tscn` | Patrulha a 4 tiles/s. Vê um personagem até 5 tiles **à frente** (não vê atrás nem atrás de parede), para, prepara o bote por 2 s e pula até onde ele está nesse momento (no máximo 5 tiles). Quem sai do lugar escapa | facão, pedra | `direcao`, `visao_tiles`, `tempo_preparo`, `bote_max_tiles`, `bote_altura_tiles` |
| `carcara/carcara.tscn` | Atravessa a tela **uma vez**, voando reto no sentido de `direcao`. Ao passar em cima de alguém (1 tile para cada lado, até 8 abaixo), para, avisa (sobe e pisca 0,4 s) e mergulha onde a pessoa estava. Acertando ou errando, sobe e segue em frente até sair da tela; não ataca de novo. Coloque fora da tela, do lado de onde ele vem | facão, pedra | `direcao`, `distancia_ativar_tiles`, `velocidade_voo`, `faixa_tiles`, `alcance_baixo_tiles`, `tempo_aviso`, `velocidade_mergulho`. Origem no centro do pássaro |
| `cacto/cacto_obstaculo.tscn` | Parado. Não morre | nada | `tamanho_tiles` |
| `cacto/cacto_atirador.tscn` | Dispara espinhos de tempos em tempos. Espinhos param na parede e em **objetos** (uma caixa na frente protege) | facão, pedra | `altura_tiles`, `atira_esquerda/direita/cima`, `intervalo`, `atraso_inicial` (para dessincronizar), `alcance_tiles`, `altura_tiro` (40 acerta os dois; acima de 70 só o matuto) |

O matuto alcança com o facão 1 tile à frente, do pé até acima da cabeça.

Uma porteira pode ter vários botões com o mesmo `id`: ela abre se qualquer um estiver apertado.

## Ideias de puzzle com as peças

- **Escorpião no túnel**: a capivara precisa esperar ele sair, ou o matuto mata na boca do túnel.
- **Caixa como escudo**: a capivara empurra a caixa na frente do cacto atirador.
- **Pedra no inimigo**: o matuto mata de longe o carcará ou a cobra arremessando a pedra.

- **Lama**: o matuto só atravessa nas costas da capivara.
- **Porteira com fresta**: deixe 1 tile livre embaixo da porteira. A capivara passa e segura o botão do outro lado.
- **Poço + tronco**: a capivara empurra o tronco na água e o matuto atravessa em cima.
- **Botão alto**: o matuto arremessa a pedra (ou a capivara) num botão que nenhum dos dois alcança.
- **Montado com pedra**: a capivara trava se o matuto estiver segurando algo — obriga a soltar antes de andar.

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

**Matuto e capivara** usam quadros desenhados a lápis, gerados por `arte/blender/personagens.py` (modelos, esqueleto e poses feitos em código no Blender) e empacotados por `arte/blender/empacotar.py` em `personagens/<nome>/quadros/` e `<nome>_quadros.tres`. Para mudar uma pose, edite `pose_matuto`/`pose_capivara` e rode:

```
blender -b --factory-startup -P arte/blender/personagens.py -- arte/blender/saida
python arte/blender/empacotar.py
```

Os inimigos ainda são desenhados e animados por código: o nó **`Visual/Boneco`** de cada cena (`boneco_matuto.gd`, `boneco_capivara.gd`, `boneco_cobra.gd`, `boneco_escorpiao.gd`, `boneco_carcara.gd`, todos herdando de `efeitos/boneco.gd`). Eles aparecem no editor também. A pose sai do estado e da velocidade de cada um: passadas que acompanham o chão, braços balançando, golpe de facão com rastro, capivara nadando e girando no ar, cobra armando o bote, carcará batendo asa e mergulhando.

Por cima vem o **molejo**: estica no pulo, achata na aterrissagem e inclina correndo. Os números ficam no Inspector do `Boneco` (grupo Molejo).

Para trocar pela arte do artista:

1. Abra a cena (ex.: `personagens/capivara/capivara.tscn`).
2. Dentro do nó **Visual**, crie um `AnimatedSprite2D` chamado **`Animacao`** e dê a ele um `SpriteFrames`.
3. Crie as animações com os nomes abaixo. Desenhe olhando para a **direita**: o jogo espelha sozinho.
4. Ajuste o `offset` do sprite para os **pés** ficarem na origem (no carcará, o centro): o molejo estica e gira a partir dali.
5. Com o `Animacao` presente, o desenho por código some e o molejo passa para o sprite. Animação que faltar é ignorada: dá para entregar aos poucos.

| Quem | Animações (nome exato) |
|---|---|
| Matuto e capivara | `parado`, `andando`, `pulando`, `caindo`, `abaixado`, `morto` |
| Só o matuto | `afundando` (lama), `segurando` e `andando_segurando` (algo nos braços), `montado` (nas costas da capivara); `facao` e `arremesso` (curtas, **sem loop**: tocam por cima e voltam para a do estado) |
| Só a capivara | `empurrando`, `nadando`, `carregada`, `arremessada` |
| Escorpião | `andando` |
| Cobra | `andando`, `preparando` (os 2 s antes do bote), `bote`, `parado` |
| Carcará | `voando`, `aviso`, `mergulho` |

Ao morrer, o personagem pisca e some numa fumaça (`efeitos/fumaca.gd`); a fase reinicia 1 s depois.

## Efeitos

- **Partículas** (`efeitos/particulas.gd`): poeira nos passos, no pulo e nas quedas fortes; respingo ao entrar e sair da água e da lama; bolhas da capivara mergulhada; pedaços dos inimigos, penas do carcará, folhas do mato e fiapos da corda cortados; faíscas quando o facão acerta. Funcionam sozinhas, nada para configurar na fase.
- **Impacto** (autoload `Impacto`): tremor de tela, congelada rápida e clarão quando um inimigo morre, quando alguém morre e (mais fraco) ao cortar mato e corda. Use `Impacto.golpe(0.5)` em peças novas.
- **Pós-processamento** (`efeitos/pos_processo.gd` + `.gdshader`): cor e vinheta do horário, textura de papel, moldura de lápis e grão, em toda fase. Só mexe na cor: não deforma os bonecos. Para ver a fase sem ele, desmarque `pos_processamento` na raiz da fase. Os valores de cada horário ficam em `cenario/cenario.gd` (`POS_TEMA`). Os raios de luz saindo do sol ou da lua são desenhados no céu, atrás das montanhas e das casas (`cenario/raios.gdshader`; força e cor por horário em `RAIOS_TEMA`).
- Nas Configurações, **Tremor e distorção** desliga o tremor, o grão, a moldura que treme e o clarão (para quem enjoa); a cor, a vinheta, o papel e os raios de luz ficam.

## Fases de teste

| Fase | O que ensina |
|---|---|
| `fases/teste_01.tscn` | Andar, pulo alto x baixo, buraco, montar nas costas, chegada |
| `fases/teste_02.tscn` | Lama, porteira com fresta, túnel, água e tronco, pedra no botão alto, mato, ponte levadiça, plataforma que cai |
| `fases/teste_03.tscn` | Escorpião, escorpião no túnel, cobra, carcará, cacto obstáculo, cacto atirador com caixa |

## Menus

O jogo abre no menu inicial (`ui/menu_principal.tscn`): Jogar, Configurações, Controles, Créditos e Sair (Sair some na versão Web). Esc ou Start abre a pausa: Continuar, Reiniciar a fase, Configurações, Controles e Menu inicial. Configurações (`ui/configuracoes.tscn`) tem volume da música, volume dos efeitos, tela cheia e tremor e distorção da tela; muda na hora e fica salvo em `user://preferencias.cfg`. F11 ou Alt+Enter também ligam e desligam a tela cheia.

A tabela de controles sai do Input Map: trocou uma tecla em Projeto > Configurações > Mapa de Entrada, a tabela já mostra a nova. O texto dos créditos fica no nó `PainelCreditos/Placa/Coluna/Texto` do menu inicial.

Visual dos menus (só no estilo do jogo: nada de papel, caderno ou lápis desenhado na tela):
- Texto a grafite na letra manuscrita Gochi Hand (`arte/terceiros/fontes/gochi_hand/`), com um contorno claro para ler em cima do cenário. Botões são só a palavra, sem caixa. Tudo isso está em `ui/tema.tres`.
- As letras tremem a 12 quadros por segundo, como o contorno dos personagens (`ui/texto_lapis.gdshader`), e o item escolhido ganha um risco de grafite embaixo (`ui/risco_foco.gd`). Quem liga os dois é `EfeitosUI.ligar()` (`ui/efeitos_ui.gd`); chame no `_ready` de uma tela nova.
- Na pausa e nos submenus, um véu claro apaga um pouco o jogo ou o cenário atrás.
- Para um painel novo, copie um `Painel...` existente: título por cima e a coluna com o conteúdo.
- O nome "CapyQuest" e o "Fase N" usam os estilos `ui/logo.tres` e `ui/titulo_grande.tres`, e se escrevem letra a letra ao aparecer.
- A troca de tela (entrar numa fase, reiniciar, voltar ao menu) são riscos de grafite cruzados que fecham a tela e abrem na tela nova (`efeitos/transicao.gdshader`).
- Os efeitos (poeira, gotas, cacos, penas, riscos do facão, fumaça) são desenhos a traço em `efeitos/tracos/` e andam a 12 quadros por segundo. O miolo branco de cada desenho pega a cor do efeito; o contorno fica a grafite.

## Sons e músicas

Os efeitos sonoros (`audio/sfx/*.wav`) e as 4 músicas do sertão (`audio/musicas/menu.wav`, `manha.wav`, `por_do_sol.wav`, `noite.wav`) são gerados por `audio/gerar_audio.py` e registrados em `audio/sons_provisorios.gd` e `autoload/audio.gd`. A fase toca automaticamente a música correspondente ao horário do nó `Cenario`. O teste `res://testes/teste_sons.tscn` avisa se algum som tocado pelo código ficou sem registro.

## Testar

- Abra a fase e aperte F6. R reinicia.
- Todos os testes automáticos de uma vez (PowerShell, na pasta do projeto): `powershell -ExecutionPolicy Bypass -File testes\rodar_testes.ps1`. Acha o Godot na Área de Trabalho sozinho; se não achar, passe `-Godot "caminho\Godot_v4.7.2-stable_win64_console.exe"`.
- Teste automático das peças: `Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_parte_b.tscn` (sai com 0 se tudo passou).
- Inimigos: `res://testes/teste_parte_c.tscn`.
- Toda fase da lista do GameManager abre, começa com os dois no chão e ninguém morre parado: `res://testes/teste_fases.tscn`. Rode depois de criar ou mexer numa fase.
- Menus e pausa: `res://testes/teste_menus.tscn`. Controles: `res://testes/teste_controles.tscn`. Cenário: `res://testes/teste_cenario.tscn`.
