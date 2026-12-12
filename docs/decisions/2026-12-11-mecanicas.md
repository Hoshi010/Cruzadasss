# Mecânicas e escopo do protótipo — decisões

Registro das respostas da equipe aos itens [PERGUNTAR] do `docs/PLANO.md`.

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Escopo | Protótipo que os outros devs vão modificar | Protótipo cria a base; equipe troca arte, sons e fases | — |
| Dimensão / linguagem | 2D, GDScript | Godot 4.7.2, time conhece GDScript | — |
| Jogadores | Co-op local, 2 no mesmo teclado | Decisão da equipe | — |
| Caboclo na lama | Afunda e morre | Torna "levar nas costas" obrigatório para atravessar lama | playtest achar punitivo demais |
| Capivara na água levando o caboclo | **Os dois morrem** (reinicia a fase) | Escolha da equipe | playtest |
| Pular na cabeça de inimigo | Não mata. Só o facão mata | Caboclo é o único que enfrenta inimigos | — |
| P1 / P2 | Caboclo = P1 (A/D andar, W pular/escalar, S descer, F pegar/arremessar, G facão). Capivara = P2 (setas andar/pular/mergulhar, K ação) | Proposta do plano aceita | equipe quiser reatribuir no Input Map |
| Pegar vs. montar na capivara | Caboclo **pula e cai em cima** dela = monta. F ao lado dela = pega para arremessar | Sem tecla extra, sem conflito no F | — |
| Nome do jogo | **CapyQuest** | Escolha da equipe | — |
| Assets provisórios | Kenney "New Platformer Pack" (CC0). Combinar com a equipe antes de baixar | Vetor/cartoon combina com a arte desenhada | artista entregar a arte final |
| Plataforma de entrega | **Só Windows** | Escolha da equipe | regras da jam exigirem Web |
| Renderer | Compatibility (OpenGL) | Decisão técnica: roda em PCs fracos dos jurados; 2D não precisa de Forward+ | — |
| Resolução | 1920×1080, stretch `canvas_items`, aspect `expand` | Arte vetorial escala bem | — |

## Parte A (movimento e câmera)

| Decisão | Escolha | Por quê | Rever quando |
|---|---|---|---|
| Feel | Estilo Fireboy & Watergirl: subida em 0,45 s (caboclo), queda 1,3× a subida, embalo de 0,12 s para acelerar | Escolha da equipe | playtest |
| Tile | 64 px. Caboclo 2 tiles de altura, capivara 1×1,5, túnel 1 tile | Recomendado, aceito | — |
| Pulos | Caboclo 4 tiles, capivara 2 tiles (medidos no teste: 4,00 e 2,00) | Recomendado, aceito | — |
| Velocidade | Iguais: 384 px/s (6 tiles/s) | Recomendado, aceito | — |
| Colisão entre os dois | Atravessam de lado; costas da capivara = plataforma só por cima (camada 12 "costas") | Recomendado, aceito | — |
| Puxo da câmera | Puxa quem está **mais à esquerda** (sentido da fase), 60 px/s, a partir de 70% da tela; paredes em 95% | Decisão técnica a partir de "A + B" | equipe quiser puxar sempre em direção ao parceiro |
| Camadas novas | 11 "bordas_camera", 12 "costas" | Necessário para as paredes da câmera e para montar | — |

## Open / deferred
- Final do jogo: decidir depois que o level designer fizer as fases.
- Prazo exato da jam (UTC e local) e regra de assets de terceiros: confirmar com a organização → `JAM.md`.
