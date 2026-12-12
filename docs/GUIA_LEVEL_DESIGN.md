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
| Lama | afunda e morre | anda normal |
| Túnel | não cabe | passa |
| Empurrar caixa/tronco | não | sim (3 tiles/s) |
| Arremesso (pedra ou capivara) | 6 tiles no chão, ~8 no topo do pulo | — |

## Montando uma fase

1. Crie a cena com raiz `Node2D` e script `res://fases/fase.gd` (copie `fases/teste_02.tscn` para começar).
2. Terreno: `pecas/bloco_terreno.tscn` (mude `tamanho_tiles`).
3. Coloque `pecas/inicio.tscn` no começo. Mova os marcadores **Caboclo** e **Capivara** (são os pés de cada um).
4. Coloque `pecas/chegada.tscn` no fim. A fase só termina com **os dois** dentro.
5. Ponha as instâncias de `caboclo.tscn`, `capivara.tscn` e uma `Camera2D` com `camera/camera_dupla.gd`. Ajuste `limit_right` da câmera para o fim da fase.
6. Adicione a fase na lista `fases` de `autoload/game_manager.gd`, na ordem.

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
| `porteira.tscn` | Abre (sobe a própria altura) quando um botão com o mesmo `id` é apertado | `id`, `tamanho_tiles`, `tempo_movimento` |
| `plataforma_corda.tscn` | O facão corta a corda. **TOMBAR**: ponte levadiça em pé na beira do vão, tomba e vira ponte. **CAIR**: plataforma pendurada que cai até bater em algo | `modo`, `comprimento_tiles`, `tomba_para_direita`, `posicao_plataforma` (CAIR). A corda precisa passar na altura do peito do caboclo |
| `mato.tscn` | Barreira que o facão corta | `tamanho_tiles` |
| `inicio.tscn` / `chegada.tscn` | Ponto A e ponto B | `chegada`: `tamanho_tiles` |

Uma porteira pode ter vários botões com o mesmo `id`: ela abre se qualquer um estiver apertado.

## Ideias de puzzle com as peças

- **Lama**: o caboclo só atravessa nas costas da capivara.
- **Porteira com fresta**: deixe 1 tile livre embaixo da porteira. A capivara passa e segura o botão do outro lado.
- **Poço + tronco**: a capivara empurra o tronco na água e o caboclo atravessa em cima.
- **Botão alto**: o caboclo arremessa a pedra (ou a capivara) num botão que nenhum dos dois alcança.
- **Montado com pedra**: a capivara trava se o caboclo estiver segurando algo — obriga a soltar antes de andar.

## Testar

- Abra a fase e aperte F6. R reinicia.
- Teste automático das peças: `Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_parte_b.tscn` (sai com 0 se tudo passou).
