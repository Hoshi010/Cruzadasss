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

## Open / deferred
- Final do jogo: decidir depois que o level designer fizer as fases.
- Prazo exato da jam (UTC e local) e regra de assets de terceiros: confirmar com a organização → `JAM.md`.
