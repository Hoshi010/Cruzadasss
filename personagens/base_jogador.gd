class_name BaseJogador
extends CharacterBody2D
## Jogador base: andar, pular e morrer. Matuto e capivara herdam deste script.
##
## Os dois usam o MESMO código; o que muda é o `prefixo` das ações (p1_/p2_)
## e os números no Inspector (cada .tscn guarda os seus).
##
## Pulo calculado a partir de altura (h, px) e tempo até o topo (t, s):
##   gravidade_subida = 2h / t²     velocidade_pulo = -2h / t     gravidade_queda = 1.3 x subida
##   matuto  4 tiles (256 px) em 0,45 s -> velocidade_pulo -1137.78, gravidade_subida 2528.4
##   capivara 2 tiles (128 px) em 0,32 s -> velocidade_pulo -800,     gravidade_subida 2500
## Com a integração meio-passo abaixo, a altura real bate com h em qualquer taxa de ticks.
##
## Para as subclasses há ganchos:
##   _movimento_especial(delta)  (retorne true para assumir o movimento do tick: nadar, ser carregado...)
##   _antes_do_movimento(delta)  _depois_do_movimento(delta)
##   _pode_pular()  _ao_pular()  _gravidade_extra()  _fator_velocidade()
##   _pode_abaixar()  _nome_animacao()
##
## Abaixar: segurando baixo no chão, a colisão encolhe (fator_abaixado) e dá para
## desviar de espinho e carcará. Abaixado não anda nem pula; só levanta se couber em pé.
## Estados são StringName para as subclasses poderem criar os seus (&"escalando"...).

signal estado_mudou(anterior: StringName, novo: StringName)
signal morreu
## Uma ação curta começou ("facao", "arremesso"...). O desenho animado escuta isto.
signal acao_tocada(nome: StringName)

const ESTADO_PARADO := &"parado"
const ESTADO_ANDANDO := &"andando"
const ESTADO_PULANDO := &"pulando"
const ESTADO_CAINDO := &"caindo"
const ESTADO_MORTO := &"morto"
const ESTADO_ABAIXADO := &"abaixado"

const TAMANHO_TILE := 64.0
const NUNCA := -1_000_000

@export_group("Controles")
## Prefixo das ações no Input Map: "p1" (matuto) ou "p2" (capivara).
@export var prefixo: StringName = &"p1"

@export_group("Andar")
## Velocidade máxima em px/s (384 = 6 tiles/s).
@export var velocidade_max: float = 384.0
## Segundos para sair do zero e chegar na velocidade máxima (embalo).
@export var tempo_ate_velocidade_max: float = 0.12
## Segundos para parar depois de soltar a tecla.
@export var tempo_ate_parar: float = 0.10
## Fração do controle horizontal que sobra no ar (1 = igual ao chão).
@export_range(0.0, 1.0) var controle_no_ar: float = 0.65

@export_group("Pulo")
## Velocidade vertical no instante do pulo (negativo = para cima).
@export var velocidade_pulo: float = -800.0
## Gravidade enquanto sobe (px/s²).
@export var gravidade_subida: float = 2500.0
## Gravidade enquanto cai. 1.3x a subida = queda "flutuante" estilo Fireboy & Watergirl.
@export var gravidade_queda: float = 3250.0
## Ao soltar o botão subindo, a velocidade é multiplicada por isto (pulo curto).
@export_range(0.1, 1.0) var corte_pulo: float = 0.5
## Gravidade extra no topo do pulo enquanto segura (1 = desligado; 0.5 = flutua no ápice).
## Ligar muda a altura real do pulo: refaça a tabela do guia de level design.
@export_range(0.3, 1.0) var fator_apice: float = 1.0
## Abaixo desta fração da velocidade de pulo, considera "no ápice".
@export_range(0.0, 1.0) var limite_apice: float = 0.4
## Velocidade máxima de queda (1280 = 20 tiles/s, menos de meio tile por tick).
@export var queda_maxima: float = 1280.0
## Tempo depois de sair da beirada em que ainda dá para pular.
@export var tempo_coyote: float = 0.10
## Tempo antes de tocar o chão em que o aperto do pulo fica guardado.
@export var tempo_buffer: float = 0.12
## Quadros finais da animação de pulo/queda tocados só no pouso. No ar, a animação
## para no quadro (total - quadros_pouso - 1) e segura até o chão.
@export var quadros_pouso: int = 1
## Altura da colisão abaixado, em fração da altura em pé.
@export_range(0.3, 1.0) var fator_abaixado: float = 0.55

var estado: StringName = ESTADO_PARADO
## 1 = olhando para a direita, -1 = esquerda.
var direcao_olhar: int = 1
## Velocidade horizontal extra vinda da câmera (puxo fraco). A câmera escreve aqui todo tick.
var puxo_x: float = 0.0
## Desligue para cutscenes, arremesso, montaria etc.
var controle_ativo: bool = true
## Efeito sonoro do pulo (nome registrado no Audio).
var som_pulo: StringName = &"pulo"

var _tick: int = 0
## Velocidade horizontal logo antes do move_and_slide (sem o puxo). Útil para quem empurra.
var _vx_antes_da_colisao: float = 0.0
var _ultimo_tick_chao: int = NUNCA
var _ultimo_tick_aperto: int = NUNCA
var _ticks_coyote: int
var _ticks_buffer: int

var _acao_esquerda: StringName
var _acao_direita: StringName
var _acao_cima: StringName
var _acao_baixo: StringName
var _acao_acao: StringName

@onready var visual: Node2D = $Visual
## Arte animada (AnimatedSprite2D "Visual/Animacao"), ou null enquanto não chega.
var animacao: AnimatedSprite2D
## Animação de ação curta tocando (ex.: facão); a do estado volta quando ela acabar.
var _acao_tocando: bool = false
## Quadro do pouso em curso (-1 = fora do pouso), o último deste pouso e os ticks até o próximo.
var _quadro_pouso: int = -1
var _ultimo_quadro_pouso: int = -1
var _ticks_pouso: int = 0
var _ticks_por_quadro_pouso: int = 1
## Abaixado (colisão encolhida).
var abaixado: bool = false
var _forma_corpo: CollisionShape2D
var _forma_em_pe: Shape2D
var _forma_abaixada: Shape2D
var _y_forma_em_pe: float = 0.0


func _ready() -> void:
	add_to_group(&"jogadores")
	_acao_esquerda = acao(&"esquerda")
	_acao_direita = acao(&"direita")
	_acao_cima = acao(&"cima")
	_acao_baixo = acao(&"baixo")
	_acao_acao = acao(&"acao")
	var taxa := float(Engine.physics_ticks_per_second)
	_ticks_coyote = roundi(tempo_coyote * taxa)
	_ticks_buffer = roundi(tempo_buffer * taxa)
	animacao = Animacao.preparar(visual)
	if animacao:
		animacao.animation_finished.connect(_ao_acabar_animacao)
		animacao.frame_changed.connect(_ao_mudar_quadro)
		Animacao.tocar(animacao, estado)
	_preparar_abaixar()


## Nome completo de uma ação deste jogador. Ex.: acao(&"cima") -> &"p1_cima".
func acao(sufixo: StringName) -> StringName:
	return StringName("%s_%s" % [prefixo, sufixo])


func _physics_process(delta: float) -> void:
	if estado == ESTADO_MORTO:
		return
	_tick += 1
	if _movimento_especial(delta):
		if abaixado:
			_levantar(true)
		_atualizar_animacao()
		return

	_atualizar_abaixar()
	var direcao := _ler_direcao()
	if is_on_floor() and velocity.y >= 0.0:
		_ultimo_tick_chao = _tick  # só renova parado no chão, nunca subindo
	if controle_ativo and Input.is_action_just_pressed(_acao_cima):
		_ultimo_tick_aperto = _tick
	var segurando_pulo := controle_ativo and Input.is_action_pressed(_acao_cima)

	_antes_do_movimento(delta)
	_mover_horizontal(direcao, delta)
	_tentar_pular(segurando_pulo)

	# Integração meio-passo: metade da gravidade antes de mover, metade depois.
	# Assim a altura do pulo bate com o calculado em qualquer taxa de ticks.
	var meia_gravidade := _gravidade_atual(segurando_pulo) * delta * 0.5
	velocity.y = minf(velocity.y + meia_gravidade, queda_maxima)

	_vx_antes_da_colisao = velocity.x
	velocity.x += puxo_x
	move_and_slide()
	velocity.x = 0.0 if is_on_wall() else _vx_antes_da_colisao
	if is_on_ceiling() and velocity.y < 0.0:
		velocity.y = 0.0  # bateu a cabeça: acaba a subida

	velocity.y = minf(velocity.y + meia_gravidade, queda_maxima)

	_depois_do_movimento(delta)
	_atualizar_olhar(direcao)
	_atualizar_estado(direcao)
	_atualizar_animacao()


func _ler_direcao() -> float:
	if not controle_ativo or abaixado:
		return 0.0
	return Input.get_axis(_acao_esquerda, _acao_direita)


func _mover_horizontal(direcao: float, delta: float) -> void:
	var alvo := direcao * velocidade_max * _fator_velocidade()
	var taxa: float
	if direcao != 0.0:
		taxa = velocidade_max / tempo_ate_velocidade_max
	else:
		taxa = velocidade_max / tempo_ate_parar
	if not is_on_floor():
		taxa *= controle_no_ar
	velocity.x = move_toward(velocity.x, alvo, taxa * delta)


func _tentar_pular(segurando_pulo: bool) -> void:
	var apertou_recente := _tick - _ultimo_tick_aperto <= _ticks_buffer
	var pisou_recente := _tick - _ultimo_tick_chao <= _ticks_coyote
	if apertou_recente and pisou_recente and _pode_pular() and not abaixado:
		velocity.y = velocidade_pulo
		_ultimo_tick_aperto = NUNCA  # consome os dois: sem pulo duplo pelo coyote
		_ultimo_tick_chao = NUNCA
		if not segurando_pulo:
			velocity.y *= corte_pulo  # apertou e soltou antes de pousar: pulo curto
		Audio.tocar_sfx(som_pulo)
		_ao_pular()
	elif controle_ativo and Input.is_action_just_released(_acao_cima) and velocity.y < 0.0:
		velocity.y *= corte_pulo


func _gravidade_atual(segurando_pulo: bool) -> float:
	var g := gravidade_queda if velocity.y > 0.0 else gravidade_subida
	if segurando_pulo and absf(velocity.y) < limite_apice * absf(velocidade_pulo):
		g *= fator_apice
	return g * _gravidade_extra()


func _atualizar_olhar(direcao: float) -> void:
	if direcao != 0.0:
		direcao_olhar = 1 if direcao > 0.0 else -1
		visual.scale.x = direcao_olhar


func _atualizar_estado(direcao: float) -> void:
	if not _estado_basico_permitido():
		return
	if is_on_floor() and abaixado:
		mudar_estado(ESTADO_ABAIXADO)
	elif is_on_floor():
		mudar_estado(ESTADO_ANDANDO if direcao != 0.0 else ESTADO_PARADO)
	else:
		mudar_estado(ESTADO_PULANDO if velocity.y < 0.0 else ESTADO_CAINDO)


func mudar_estado(novo: StringName) -> void:
	if novo == estado or estado == ESTADO_MORTO:
		return  # morto não muda mais de estado (a fase vai reiniciar)
	var anterior := estado
	estado = novo
	estado_mudou.emit(anterior, novo)
	if _acao_tocando:
		return
	if novo == ESTADO_PULANDO:
		_quadro_pouso = -1  # pulou de novo: cancela o pouso
		Animacao.tocar(animacao, _nome_animacao(), true)
	elif novo == ESTADO_CAINDO:
		_quadro_pouso = -1
		if not _anim_do_ar_tocando():  # caiu sem pular: começa no quadro segurado
			Animacao.tocar(animacao, _nome_animacao(), true)
			_segurar_no_ar()
	elif _estado_de_chao(novo) and _quadro_pouso >= 0:
		return  # pousando: os quadros de pouso seguem até acabar
	elif _estado_de_chao(novo) and _anim_do_ar_tocando():
		if not _iniciar_pouso():
			Animacao.tocar(animacao, _nome_animacao())
	else:
		Animacao.tocar(animacao, _nome_animacao())


## Toca uma animação curta de ação (não em loop no SpriteFrames), por cima da do estado.
func tocar_acao(nome: StringName) -> void:
	acao_tocada.emit(nome)
	if Animacao.tocar(animacao, nome, true):
		_acao_tocando = true


func _ao_acabar_animacao() -> void:
	if _acao_tocando:
		_acao_tocando = false
		Animacao.tocar(animacao, _nome_animacao())


## Toca a animação certa para o momento e acerta a velocidade da corrida (os pés não
## escorregam: a passada acompanha a velocidade real).
func _atualizar_animacao() -> void:
	if animacao == null:
		return
	if _quadro_pouso >= 0:
		_avancar_pouso()
	if _quadro_pouso >= 0:
		animacao.speed_scale = 1.0
		return  # pousando: os quadros de pouso seguem até acabar
	var nome := _nome_animacao()
	var no_ar := (nome == ESTADO_PULANDO or nome == ESTADO_CAINDO) and _anim_do_ar_tocando()
	if not _acao_tocando and not no_ar:  # no ar, a sequência do pulo não recomeça
		Animacao.tocar(animacao, nome)
	if estado == ESTADO_ANDANDO:
		animacao.speed_scale = clampf(absf(velocity.x) / velocidade_max, 0.35, 1.3)
	else:
		animacao.speed_scale = 1.0


## No ar, o pulo/queda para no quadro segurado; os quadros de pouso só aparecem no pouso.
func _ao_mudar_quadro() -> void:
	if _quadro_pouso >= 0 or not _anim_do_ar_tocando():
		return
	var segurado := _quadro_segurado()
	if animacao.frame < segurado:
		return
	animacao.pause()
	if animacao.frame != segurado:
		animacao.frame = segurado


## Último quadro do ar: os `quadros_pouso` seguintes são tocados só no pouso.
func _quadro_segurado() -> int:
	return maxi(0, animacao.sprite_frames.get_frame_count(animacao.animation) - quadros_pouso - 1)


## Caiu sem pular: mostra o quadro segurado do ar, sem tocar a sequência do início.
func _segurar_no_ar() -> void:
	if animacao == null or not _anim_do_ar_tocando():
		return
	animacao.frame = _quadro_segurado()
	animacao.pause()


func _anim_do_ar_tocando() -> bool:
	return animacao != null and (animacao.animation == ESTADO_PULANDO or animacao.animation == ESTADO_CAINDO)


func _estado_de_chao(novo: StringName) -> bool:
	return novo == ESTADO_PARADO or novo == ESTADO_ANDANDO or novo == ESTADO_ABAIXADO


## Pousou: toca os `quadros_pouso` quadros depois do segurado. Sem quadros sobrando, retorna false.
func _iniciar_pouso() -> bool:
	var nome := animacao.animation
	var total := animacao.sprite_frames.get_frame_count(nome)
	var primeiro := _quadro_segurado() + 1
	if quadros_pouso <= 0 or primeiro >= total:
		return false
	var fps := maxf(animacao.sprite_frames.get_animation_speed(nome), 1.0)
	_ticks_por_quadro_pouso = maxi(1, roundi(float(Engine.physics_ticks_per_second) / fps))
	_ultimo_quadro_pouso = mini(total - 1, primeiro + quadros_pouso - 1)
	_quadro_pouso = primeiro
	_ticks_pouso = _ticks_por_quadro_pouso
	animacao.pause()
	animacao.frame = _quadro_pouso
	return true


## Passa ao próximo quadro de pouso quando o tempo do atual acaba.
func _avancar_pouso() -> void:
	_ticks_pouso -= 1
	if _ticks_pouso > 0:
		return
	_quadro_pouso += 1
	if _quadro_pouso > _ultimo_quadro_pouso:
		_quadro_pouso = -1  # acabou o pouso: volta à animação normal
		return
	animacao.frame = _quadro_pouso
	_ticks_pouso = _ticks_por_quadro_pouso


# --- Abaixar ----------------------------------------------------------------------

func _preparar_abaixar() -> void:
	for filho in get_children():
		var forma := filho as CollisionShape2D
		if forma and forma.shape and not forma.disabled:
			_forma_corpo = forma
			break
	if _forma_corpo == null:
		return
	_forma_em_pe = _forma_corpo.shape
	_y_forma_em_pe = _forma_corpo.position.y
	_forma_abaixada = _forma_em_pe.duplicate()
	if _forma_abaixada is CapsuleShape2D:
		var capsula := _forma_abaixada as CapsuleShape2D
		if _deitada(_forma_corpo):  # cápsula deitada: a altura é o diâmetro
			capsula.radius *= fator_abaixado
		else:
			capsula.height = maxf(capsula.radius * 2.0, capsula.height * fator_abaixado)
	elif _forma_abaixada is RectangleShape2D:
		var retangulo := _forma_abaixada as RectangleShape2D
		retangulo.size.y *= fator_abaixado


func _atualizar_abaixar() -> void:
	if _forma_corpo == null:
		return
	var quer := controle_ativo and is_on_floor() and _pode_abaixar() \
		and Input.is_action_pressed(_acao_baixo)
	if quer and not abaixado:
		_abaixar()
	elif not quer and abaixado:
		_levantar(false)


func _abaixar() -> void:
	abaixado = true
	var antes := _altura_forma(_forma_corpo, _forma_em_pe)
	var depois := _altura_forma(_forma_corpo, _forma_abaixada)
	_forma_corpo.shape = _forma_abaixada
	_forma_corpo.position.y = _y_forma_em_pe + (antes - depois) * 0.5  # pés no mesmo lugar


## Volta a ficar em pé. Sem `forcar`, só levanta se couber (nada em cima da cabeça).
func _levantar(forcar: bool) -> void:
	_forma_corpo.shape = _forma_em_pe
	_forma_corpo.position.y = _y_forma_em_pe
	if not forcar and test_move(global_transform, Vector2(0.0, -1.0)):
		_abaixar()  # teto baixo: continua abaixado
		return
	abaixado = false


## Mata o personagem. O GameManager reinicia a fase inteira.
func morrer() -> void:
	if estado == ESTADO_MORTO:
		return
	var anterior := estado
	estado = ESTADO_MORTO
	estado_mudou.emit(anterior, estado)
	velocity = Vector2.ZERO
	collision_layer = 0  # morto não segura nem empurra ninguém
	_acao_tocando = false
	_quadro_pouso = -1
	Animacao.tocar(animacao, ESTADO_MORTO)
	Audio.tocar_sfx(&"morte", 0.0)
	Impacto.golpe(1.0)
	morreu.emit()
	Eventos.jogador_morreu.emit(self)
	_animar_morte()


## Pisca vermelho e branco e some numa nuvem de fumaça. A fase reinicia logo depois
## (GameManager.espera_apos_morte). Troque aqui quando a animação final chegar.
func _animar_morte() -> void:
	var piscar := create_tween()
	for i in 4:
		piscar.tween_property(visual, "modulate", Color(1.0, 0.3, 0.3), 0.06)
		piscar.tween_property(visual, "modulate", Color(3.0, 3.0, 3.0), 0.06)
	piscar.tween_callback(func() -> void:
		Fumaca.soltar(get_parent(), global_position + Vector2(0, -altura_corpo() * 0.5))
		hide())


## Altura do corpo em px (para centralizar efeitos). Lê a forma de colisão.
func altura_corpo() -> float:
	for filho in get_children():
		var forma := filho as CollisionShape2D
		if forma and forma.shape:
			return _altura_forma(forma, forma.shape)
	return TAMANHO_TILE


## Altura de uma forma na tela, contando a rotação do nó (a cápsula da capivara é deitada).
static func _altura_forma(forma: CollisionShape2D, shape: Shape2D) -> float:
	var tamanho := shape.get_rect().size
	return tamanho.x if _deitada(forma) else tamanho.y


static func _deitada(forma: CollisionShape2D) -> bool:
	return absf(sin(forma.rotation)) > 0.7


func esta_vivo() -> bool:
	return estado != ESTADO_MORTO


# --- Ganchos para as subclasses -------------------------------------------

## Retorne true quando a subclasse cuidou sozinha do movimento neste tick
## (nadando, sendo carregada, arremessada, afundando na lama...).
func _movimento_especial(_delta: float) -> bool:
	return false


## Multiplicador da velocidade de andar (ex.: 0.7 levando alguém nas costas, 0 travada).
func _fator_velocidade() -> float:
	return 1.0


## Antes de calcular o movimento (ex.: ler botão de ação, entrar em água).
func _antes_do_movimento(_delta: float) -> void:
	pass


## Depois do move_and_slide (ex.: checar o que tocou).
func _depois_do_movimento(_delta: float) -> void:
	pass


## Retorne false quando não pode abaixar (ex.: carregando alguém).
func _pode_abaixar() -> bool:
	return true


## Nome da animação para o momento. Por padrão, o do estado; as subclasses trocam
## (ex.: "segurando" com algo nos braços, "empurrando").
func _nome_animacao() -> StringName:
	return estado


## Retorne false para bloquear o pulo (ex.: carregando algo pesado).
func _pode_pular() -> bool:
	return true


## Chamado no tick em que o pulo sai (som, poeira...).
func _ao_pular() -> void:
	pass


## Multiplicador de gravidade (ex.: 0 escalando, 0.3 nadando).
func _gravidade_extra() -> float:
	return 1.0


## Retorne false quando a subclasse controla o estado (ex.: &"escalando").
func _estado_basico_permitido() -> bool:
	return true
