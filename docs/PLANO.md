# Plano — "Cruzadasss" · Piauí Indie Game Jam (tema: "Cruzando a distância.")

## Context
Game jam de 48h começou em 2026-12-11. Equipe de 3: 2 devs (um faz o level design) + 1 artista. Engine Godot 4.7.2 (já baixado em `C:\Users\usuario\Desktop\Godot_v4.7.2-stable_win64.exe\`). Repositório do time: https://github.com/Hoshi010/Cruzadasss (público; hoje só tem `.gitattributes`, `.gitignore` e `README.md`). Pasta local `C:\Users\usuario\Desktop\GameJan` está vazia.

Um dev faz o **protótipo**: código base, peças de fase e algumas fases de teste. Depois a equipe modifica: fases finais, arte nova, animações, sons. O final do jogo NÃO está decidido: fica para depois que o level designer fizer as fases.

---

## Regras de colaboração
- **Liberdade criativa é da equipe.** Decisões de design, arte e mecânica são discutidas antes de implementar. Itens marcados **[PERGUNTAR]** abaixo precisam de resposta antes de implementar.
- **Level design é do outro dev.** O protótipo só traz fases de TESTE e um kit de peças fácil de montar.
- **Código sob controle (dica do veterano):** legível, comentado em português, valores ajustáveis via `@export` no Inspector, nada "mágico".
- Downloads de assets: combinar com a equipe antes (nome, origem, tamanho).

## Dicas do veterano (aplicadas)
1. Jogo pequeno → é só um protótipo.
2. Regra do 3 → 3 habilidades por personagem, 3 inimigos móveis, 3 fases de teste.
3. Pausas para gerar builds → marcos B1, B2, B3 no cronograma.
4. Dormir → blocos de sono no cronograma.

---

## FASE 1 — Setup do repositório e projeto
1. `git clone https://github.com/Hoshi010/Cruzadasss .` dentro de `GameJan` (pasta vazia).
2. Criar projeto Godot na raiz do repo (`project.godot`), renderer **Compatibility** (roda em PCs fracos; entrega só Windows).
3. `.gitignore` com `.godot/`, `*.import` NÃO ignorado (Godot 4 versiona `.import`), `export/`, `*.tmp`. `.gitattributes`: `* text=auto eol=lf`.
4. Configurações:
   - Resolução base **1920×1080**, `stretch mode = canvas_items`, `aspect = expand` (arte vetorial escala bem).
   - Física 2D: gravidade 2400 px/s² (pulo "snappy", ajustável).
   - Camadas de física nomeadas: 1 `mundo`, 2 `caboclo`, 3 `capivara`, 4 `inimigos`, 5 `objetos`, 6 `agua`, 7 `lama`, 8 `perigos`, 9 `projeteis`, 10 `tuneis`.
5. Estrutura de pastas (cada pessoa tem sua área → menos conflito no Git):
```
res://
  autoload/        GameManager.gd, Eventos.gd, Audio.gd        (protótipo)
  personagens/     base_jogador.gd, caboclo/, capivara/         (protótipo → devs)
  inimigos/        cobra/, carcara/, escorpiao/, cacto/         (protótipo → devs)
  pecas/           caixa, tronco, botao, porteira, cipo...      (protótipo; level designer USA)
  fases/           teste_01..03.tscn (protótipo) | fase_01.. (level designer)
  ui/              menu, pausa, transicao, fim_placeholder
  camera/          camera_dupla.gd
  arte/            terceiros/ (assets grátis) | equipe/ (artista)
  audio/           terceiros/ | equipe/
  docs/            GUIA_LEVEL_DESIGN.md, CREDITOS.md, CONTROLES.md
```

---

## FASE 2 — Sistemas (detalhe técnico)

### 2.1 Autoloads
- **Eventos.gd**: barramento de sinais (`jogador_morreu`, `fase_concluida`, `botao_mudou(id, ativo)`).
- **GameManager.gd**: lista ordenada de fases (`@export var fases: Array[PackedScene]`), `reiniciar_fase()` com fade, `proxima_fase()`, ao acabar a lista → `ui/fim_placeholder.tscn` ("Fim — a definir"). Tecla de reiniciar manual.
- **Audio.gd**: `tocar_sfx(nome)`, `tocar_musica(nome)` com volume por barramento (Master/Musica/SFX).

### 2.2 Jogador base (`base_jogador.gd`, CharacterBody2D)
- Máquina de estados simples (enum): `PARADO, ANDANDO, PULANDO, CAINDO, + estados específicos`.
- Input por prefixo (`p1_`/`p2_`) → mesmo script serve pros dois.
- Coyote time (0.1 s) e jump buffer (0.1 s): deixam o pulo justo.
- Tudo `@export`: velocidade, força de pulo, gravidade, aceleração.
- Morte → `Eventos.jogador_morreu` → GameManager reinicia a fase inteira.

### 2.3 Caboclo (alto, chapéu de couro) — 3 habilidades
1. **Pular alto / escalar**: pulo ~2× o da capivara. Escala superfícies do grupo `escalavel` (cipó, escada, parede de pedra marcada) segurando cima/baixo.
2. **Pegar e arremessar**: botão de ação perto de algo do grupo `carregavel` (a capivara ou objetos leves) → objeto vai para cima da cabeça; segurando, apertar de novo → arremesso em arco (direção do olhar + para cima; força `@export`). Capivara arremessada vira projétil por ~0.5 s e então recupera controle.
3. **Facão**: hitbox Area2D ativa ~0.15 s na frente. Mata cobra, carcará, escorpião, **cacto atirador**; corta peças do grupo `cortavel` (mato, cipó-barreira, corda que segura plataforma). NÃO corta o cacto-obstáculo.
- Fraquezas: morre em **água funda**. Não cabe em **túnel**. Em **lama** → **afunda e morre** (decidido).

### 2.4 Capivara (menor) — 5 habilidades em 3 grupos
1. **Atravessar terreno**:
   - Água funda: nada (flutua na superfície, mergulha segurando baixo).
   - Lama: anda normal.
   - Túnel: cabe (hitbox baixa).
2. **Empurrar**: só ela move objetos `empurravel` (caixa pesada, tronco). Tronco flutua: ela empurra pela água e vira ponte para o caboclo.
3. **Levar nas costas**: caboclo **pula e cai em cima dela** para montar (F ao lado dela = pegar para arremessar) → ela anda carregando (mais lenta). Uso principal: atravessar lama. **Só em terra**: ao entrar em água funda carregando, ela afunda → **os dois morrem, reinicia a fase** (decidido).
- Pulo baixo. Sem ataque.

### 2.5 Câmera única compartilhada pelos 2 (`camera_dupla.gd`, sem tela dividida) — decisão: A + B
- Segue o **ponto médio** dos dois, com suavização, travada nos limites da fase.
- **Puxo fraco**: se a distância horizontal passa de `limite_puxo` (~70% da largura da tela), quem está atrás recebe velocidade extra para a frente `forca_puxo` (padrão BEM baixo, ~60 px/s vs. 320 px/s de caminhada) → dá para resistir andando contra.
- **Borda**: paredes invisíveis nas bordas da câmera (~95%) impedem que alguém saia da tela.
- Todos os valores `@export` para ajuste fino.

### 2.6 Inimigos e perigos (3 inimigos móveis + cactos)
| Nome | Comportamento | Morre com |
|---|---|---|
| **Cobra** | Patrulha rápida, pula (periodicamente e quando um jogador chega perto) | Facão |
| **Escorpião** | Lento, só vai e volta; colocável dentro de túneis (perigo para a capivara) | Facão |
| **Carcará** | Paira no alto; quando um jogador passa embaixo, mergulha em diagonal e volta a subir | Facão |
| **Cacto obstáculo** | Parado; encostar = morte | Não morre |
| **Cacto atirador** | Atira espinhos em intervalo/direção configuráveis | Facão |
- Encostar em inimigo/espinho/projétil = morte → reinicia fase.
- Patrulha usa RayCast2D (beira de plataforma e parede) → level designer só posiciona.
- Pular na cabeça de inimigo **não mata** (decidido). Só o facão.

### 2.7 Kit de peças para o level designer (`res://pecas/`)
Cada peça é uma cena arrastável com parâmetros no Inspector:
- `caixa.tscn` — empurrável (só capivara), caboclo sobe em cima.
- `tronco.tscn` — empurrável, flutua na água, vira ponte.
- `pedra_leve.tscn` — carregável/arremessável pelo caboclo (ex.: jogar em botão).
- `botao.tscn` + `porteira.tscn` — botão de pressão (ativado por personagem, caixa ou pedra); `id` liga botão ↔ porteira. Opção "fica apertado" ou "só enquanto pressionado".
- `plataforma_corda.tscn` — plataforma presa por corda; facão corta → cai/vira ponte.
- `mato.tscn` — barreira cortável.
- `agua_funda.tscn`, `lama.tscn` — áreas redimensionáveis.
- `tunel.tscn` — passagem baixa.
- `cipo_escalavel.tscn` — superfície escalável.
- `inicio.tscn` (ponto A: 2 marcadores de spawn) e `chegada.tscn` (ponto B: fase conclui só com **os dois** dentro).
- Terreno: TileMapLayer com tileset dos assets grátis.
- `docs/GUIA_LEVEL_DESIGN.md`: como montar uma fase passo a passo, tabela de alturas de pulo (quantos tiles cada um alcança), lista de peças e parâmetros.

### 2.8 UI
- Menu inicial (Jogar / Controles / Sair), tela de controles, pausa (Esc: Continuar / Reiniciar / Menu), fade entre fases, texto "Fase X", tela "Fim — a definir".
- Nome do jogo: **CapyQuest** (decidido).

### 2.9 Controles (padrão editável no Input Map)
- Controles **decididos** (proposta aceita):
  - Caboclo (P1): `A/D` andar, `W` pular/escalar, `S` descer, `F` pegar/arremessar, `G` facão.
  - Capivara (P2): `←/→` andar, `↑` pular, `↓` mergulhar, `K` ação. Montar = caboclo pula em cima dela; desmontar = caboclo pula.
  - `R` reiniciar fase, `Esc` pausa. Suporte opcional a 2 controles (gamepad).

### 2.10 Arte e som provisórios (assets grátis vetor)
- Tiles/cenário/props: pacotes **CC0 da Kenney** em estilo vetor/cartoon (ex.: "New Platformer Pack", "Platformer Pack Redux"). Confirmar o pacote exato antes de baixar.
- Personagens: não existem capivara/caboclo prontos → silhuetas vetoriais simples feitas no Godot (Polygon2D) com proporção certa (capivara baixa e larga; caboclo alto com chapéu), trocáveis pela arte do artista (um `Sprite2D`/`AnimatedSprite2D` por personagem, mesmo nó).
- Sons: pacotes CC0 Kenney (impacto, pulo, interface) + música CC0 (OpenGameArt).
- `docs/CREDITOS.md` com origem e licença de tudo.
- **Atenção:** confirmar com a organização se a jam aceita assets de terceiros e se exige créditos (não aparecia nas fotos).

### 2.11 Fases de TESTE (do protótipo, substituíveis)
1. `teste_01` — movimento, pulo alto vs. baixo, escalar, túnel, chegada (ensina cada um).
2. `teste_02` — água funda + tronco-ponte, lama + levar nas costas, caixa + botão + porteira, arremessar capivara.
3. `teste_03` — facão, cobra, escorpião no túnel, carcará, cacto atirador vs. obstáculo, combinação.

---

## Cronograma 48h (horas relativas ao início do código; ajustar ao relógio real)
| Horas | Protótipo | Equipe |
|---|---|---|
| H0–H1 | Fase 1 (setup) | Artista: esboços dos 2 personagens |
| H1–H6 | Jogador base, caboclo, capivara, câmera única compartilhada, reinício | Level designer: rascunhos no papel |
| **H6 — Build B1** | Exportar e testar: só movimento + câmera | Todos jogam e dão feedback |
| H6–H12 | Água, lama, túnel, costas, pegar/arremessar, peças | Artista: personagens finais |
| H12–H20 | **DORMIR** | **DORMIR** (revezar se precisar) |
| H20–H26 | Inimigos + cactos + facão; guia de level design | Level designer começa as fases |
| **H26 — Build B2** | Exportar e testar: tudo jogável nas fases de teste | Feedback |
| H26–H34 | UI, áudio, créditos; integrar arte entregue | Fases reais; animações |
| H34–H40 | **DORMIR** curto | |
| H40–H44 | Ajustes de feel, bugs; decidir o final | Integrar fases e sons finais |
| **H44 — Build B3 (final)** | Exportar Windows | Testar o .exe fora do projeto |
| H44–H48 | Margem para enviar (não criar nada novo) | Enviar |

---

## Verificação
- **A cada script**: `Godot_v4.7.2-stable_win64_console.exe --headless --path C:\Users\usuario\Desktop\GameJan --check-only --script res://<arquivo>.gd` (erro de parse = não avança).
- **Projeto carrega**: `--headless --path ... --quit` sem erros no console.
- **Cada fase abre**: rodar `--headless` carregando a cena da fase por alguns frames e sair (script de teste em `res://testes/`).
- **Playtest manual** (checklist em `docs/`): cada habilidade, cada morte reinicia, chegada exige os dois, puxo da câmera fraco e resistível, nenhuma fase travada.
- **Builds B1/B2/B3**: export **só Windows** (decidido). Templates de exportação 4.7.2 precisam ser instalados.

## Itens [PERGUNTAR]
Todos respondidos em 2026-12-11. Ver `docs/decisions/2026-12-11-mecanicas.md`.
