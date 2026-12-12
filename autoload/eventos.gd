extends Node
## Barramento de sinais global (autoload "Eventos").
##
## Sistemas que não se conhecem conversam por aqui:
##   quem avisa:  Eventos.jogador_morreu.emit(self)
##   quem escuta: Eventos.jogador_morreu.connect(_ao_jogador_morrer)
## Declare aqui TODO sinal que cruza sistemas, para ficar fácil de achar.

## Um personagem morreu (inimigo, buraco, água, lama...). O GameManager reinicia a fase.
signal jogador_morreu(jogador: Node)

## Os dois personagens chegaram ao ponto B.
signal fase_concluida

## Uma fase acabou de carregar e está pronta para jogar.
signal fase_iniciada(indice: int)

## Um botão de pressão mudou de estado. Porteiras com o mesmo id escutam este sinal.
## `botao` é quem avisou: assim dois botões com o mesmo id não se atrapalham.
signal botao_mudou(id: StringName, ativo: bool, botao: Node)
