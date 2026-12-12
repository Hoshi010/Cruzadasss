class_name Escorpiao
extends Patrulheiro
## Escorpião: lento, só vai e volta. Baixinho, cabe em túnel (perigo para a capivara).


func _physics_process(delta: float) -> void:
	_patrulhar(delta)
