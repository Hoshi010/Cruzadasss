class_name Configuracoes
extends GridContainer
## Volume da música, volume dos efeitos, tela cheia e tremor/distorção da tela. Muda na hora e fica salvo (Preferencias).
## Usado no menu inicial e na pausa.


func _ready() -> void:
	%Musica.value = Preferencias.musica * 100.0
	%Efeitos.value = Preferencias.efeitos * 100.0
	_mostrar_porcentagens()
	%Musica.value_changed.connect(_ao_mudar_musica)
	%Efeitos.value_changed.connect(_ao_mudar_efeitos)
	%TelaCheia.toggled.connect(_ao_mudar_tela_cheia)
	%EfeitosTela.toggled.connect(_ao_mudar_efeitos_tela)
	visibility_changed.connect(_atualizar_tela_cheia)
	_atualizar_tela_cheia()


func _ao_mudar_musica(valor: float) -> void:
	Preferencias.musica = valor / 100.0
	Preferencias.aplicar_audio()
	Preferencias.salvar()
	_mostrar_porcentagens()


func _ao_mudar_efeitos(valor: float) -> void:
	Preferencias.efeitos = valor / 100.0
	Preferencias.aplicar_audio()
	Preferencias.salvar()
	_mostrar_porcentagens()
	Audio.tocar_sfx(&"ui_mover", 0.0)  # para ouvir o volume novo


func _ao_mudar_tela_cheia(ligada: bool) -> void:
	if ligada == Preferencias.tela_cheia:
		return
	GameManager.alternar_tela_cheia()
	_atualizar_tela_cheia()


func _ao_mudar_efeitos_tela(ligados: bool) -> void:
	Preferencias.efeitos_tela = ligados
	Preferencias.salvar()
	_atualizar_tela_cheia()
	for pos in get_tree().get_nodes_in_group(&"pos_processo"):
		pos.atualizar_preferencias()


func _mostrar_porcentagens() -> void:
	%PorcentagemMusica.text = "%d%%" % roundi(%Musica.value)
	%PorcentagemEfeitos.text = "%d%%" % roundi(%Efeitos.value)


## F11 também muda a tela cheia; ao abrir o painel, os botões mostram o estado certo.
func _atualizar_tela_cheia() -> void:
	%TelaCheia.set_pressed_no_signal(Preferencias.tela_cheia)
	%TelaCheia.text = "Ligada" if Preferencias.tela_cheia else "Desligada"
	%EfeitosTela.set_pressed_no_signal(Preferencias.efeitos_tela)
	%EfeitosTela.text = "Ligados" if Preferencias.efeitos_tela else "Desligados"
