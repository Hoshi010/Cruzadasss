class_name AlvoCorte
extends Area2D
## Área que o facão pode cortar (ex.: a corda da plataforma). Avisa pelo sinal `cortado`.

signal cortado(quem: Node)


func receber_facao(quem: Node) -> void:
	cortado.emit(quem)
