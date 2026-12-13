"""Gera a trilha sonora (baião, forró e xote) e os efeitos sonoros do CapyQuest.

Instrumentos sintetizados com numpy:
- Sanfona (palhetas harmônicas com leve desafinação/chorus)
- Pífano (flauta nordestina com sopro suave)
- Viola sertaneja (corda dedilhada via Karplus-Strong)
- Zabumba (bumbo grave + bacalhau agudo)
- Triângulo (parciais metálicos inarmônicos)

Todos os loops têm número exato de compassos e cauda circular (wrap-around),
garantindo emendo contínuo sem clique.

Uso:
    python audio/gerar_audio.py
"""

import math
import os
import wave
import numpy as np

TAXA = 22050
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_MUSICAS = os.path.join(RAIZ, "audio", "musicas")
PASTA_SFX = os.path.join(RAIZ, "audio", "sfx")


def salvar_wav(caminho: str, sinal: np.ndarray, pico_db: float = -3.0) -> None:
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    pico = float(np.max(np.abs(sinal)))
    if pico > 1e-6:
        alvo = 10.0 ** (pico_db / 20.0)
        sinal = sinal * (alvo / pico)
    sinal = np.clip(sinal, -1.0, 1.0)
    pcm = (sinal * 32767.0).astype(np.int16)
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes(pcm.tobytes())


def nota_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def somar_circular(buf: np.ndarray, inicio: int, som: np.ndarray, ganho: float = 1.0) -> None:
    """Soma `som` no buffer em loop circular para que a cauda do fim emende no início."""
    n = len(buf)
    m = len(som)
    idx = (inicio + np.arange(m)) % n
    np.add.at(buf, idx, som * ganho)


def sanfona(freq: float, dur: float) -> np.ndarray:
    """Timbre de acordeon/sanfona: duas palhetas levemente desafinadas + harmônicos."""
    n = max(1, int(dur * TAXA))
    t = np.arange(n, dtype=np.float64) / TAXA
    # Leve chorus entre duas palhetas (f e f*1.003) + vibrato sutil
    vib = 1.0 + 0.004 * np.sin(2.0 * np.pi * 5.2 * t)
    ph1 = 2.0 * np.pi * np.cumsum(freq * vib) / TAXA
    ph2 = 2.0 * np.pi * np.cumsum(freq * 1.0032 * vib) / TAXA
    sig = (
        0.55 * np.sin(ph1) + 0.45 * np.sin(ph2)
        + 0.30 * np.sin(2.0 * ph1) + 0.22 * np.sin(2.0 * ph2)
        + 0.16 * np.sin(3.0 * ph1)
        + 0.09 * np.sin(4.0 * ph1)
        + 0.05 * np.sin(5.0 * ph1)
    )
    ataque = min(n, int(0.025 * TAXA))
    solta = min(n, int(0.055 * TAXA))
    env = np.ones(n, dtype=np.float64)
    if ataque > 0:
        env[:ataque] = np.linspace(0.0, 1.0, ataque)
    if solta > 0:
        env[-solta:] *= np.linspace(1.0, 0.0, solta)
    return sig * env * 0.42


def pifano(freq: float, dur: float) -> np.ndarray:
    """Flauta nordestina de bambu: fundamental limpa + 2º harmônico + sopro curto."""
    n = max(1, int(dur * TAXA))
    t = np.arange(n, dtype=np.float64) / TAXA
    rng = np.random.default_rng(int(freq * 100) % 99991)
    vib = 1.0 + 0.007 * np.sin(2.0 * np.pi * 5.8 * t) * np.minimum(1.0, t / 0.12)
    ph = 2.0 * np.pi * np.cumsum(freq * vib) / TAXA
    sopro = rng.normal(0.0, 0.08, n) * np.exp(-t * 14.0)
    sig = 0.78 * np.sin(ph) + 0.22 * np.sin(2.0 * ph) + 0.06 * np.sin(3.0 * ph) + sopro
    ataque = min(n, int(0.02 * TAXA))
    solta = min(n, int(0.05 * TAXA))
    env = np.ones(n, dtype=np.float64)
    if ataque > 0:
        env[:ataque] = np.linspace(0.0, 1.0, ataque)
    if solta > 0:
        env[-solta:] *= np.linspace(1.0, 0.0, solta)
    return sig * env * 0.45


def viola(freq: float, dur: float, brilho: float = 0.992) -> np.ndarray:
    """Corda dedilhada de viola caipira/sertaneja (Karplus-Strong)."""
    n = max(1, int(dur * TAXA))
    atraso = max(2, int(round(TAXA / freq)))
    rng = np.random.default_rng(int(freq * 131) % 99991)
    linha = rng.uniform(-1.0, 1.0, atraso)
    linha -= np.mean(linha)
    saida = np.zeros(n, dtype=np.float64)
    for i in range(n):
        idx = i % atraso
        prox = (idx + 1) % atraso
        saida[i] = linha[idx]
        linha[idx] = brilho * 0.5 * (linha[idx] + linha[prox])
    solta = min(n, int(0.04 * TAXA))
    if solta > 0:
        saida[-solta:] *= np.linspace(1.0, 0.0, solta)
    return saida * 0.55


def zabumba_bumbo(dur: float = 0.22) -> np.ndarray:
    """Pancada grave da zabumba (pele de baixo)."""
    n = int(dur * TAXA)
    t = np.arange(n, dtype=np.float64) / TAXA
    freq = 64.0 + 95.0 * np.exp(-t * 28.0)
    ph = 2.0 * np.pi * np.cumsum(freq) / TAXA
    return np.sin(ph) * np.exp(-t * 11.0) * 0.85


def zabumba_bacalhau(dur: float = 0.08) -> np.ndarray:
    """Toque seco e agudo da vareta (bacalhau) na pele de baixo."""
    n = int(dur * TAXA)
    t = np.arange(n, dtype=np.float64) / TAXA
    rng = np.random.default_rng(42)
    ruido = rng.normal(0.0, 1.0, n)
    tom = np.sin(2.0 * np.pi * 240.0 * t) * 0.45
    return (ruido * 0.55 + tom) * np.exp(-t * 42.0) * 0.55


def triangulo(aberto: bool = False) -> np.ndarray:
    """Triângulo metálico nordestino (aberto = mais longo, abafado = curtinho)."""
    dur = 0.16 if aberto else 0.055
    n = int(dur * TAXA)
    t = np.arange(n, dtype=np.float64) / TAXA
    parciais = [2640.0, 3890.0, 5210.0, 6730.0]
    sig = sum(np.sin(2.0 * np.pi * f * t) * (0.45 ** i) for i, f in enumerate(parciais))
    decaimento = 16.0 if aberto else 58.0
    return sig * np.exp(-t * decaimento) * (0.24 if aberto else 0.14)


def montar_musica_manha() -> np.ndarray:
    """Baião alegre em Ré Mixolídio (112 BPM, 8 compassos 4/4)."""
    bpm = 112.0
    semicol = 60.0 / bpm / 4.0  # 1/16
    passos = 8 * 16  # 128 semicolcheias
    total = int(round(passos * semicol * TAXA))
    buf = np.zeros(total, dtype=np.float64)

    bumbo = zabumba_bumbo()
    bacalhau = zabumba_bacalhau()
    tri_ab = triangulo(True)
    tri_fe = triangulo(False)

    # Ritmo de baião em cada compasso (16 semicolcheias)
    for comp in range(8):
        base = comp * 16
        # Zabumba clássica do baião: bumbo em 0, 6, 12; bacalhau em 4, 10, 14
        for p, g in [(0, 0.72), (6, 0.62), (12, 0.55)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), bumbo, g)
        for p, g in [(4, 0.42), (10, 0.35), (14, 0.32)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), bacalhau, g)
        # Triângulo: tchi-tchi-TÍ-tchi
        for p in range(16):
            ab = (p % 4 == 2)
            somar_circular(buf, int((base + p) * semicol * TAXA), tri_ab if ab else tri_fe, 0.55)

    # Harmonia de baixo/viola: D - C - G - D (x2)
    acordes = [50, 48, 43, 50, 50, 48, 45, 50]  # D3, C3, G2, D3, D3, C3, A2, D3
    for comp, raiz in enumerate(acordes):
        base = comp * 16
        for p, semi in [(0, 0), (4, 7), (6, 12), (10, 7), (12, 10 if raiz == 50 else 7)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), viola(nota_hz(raiz + semi), semicol * 3.2), 0.34)
        # Acorde leve de sanfona no contratempo
        for p in (2, 10):
            for intv in (12, 16, 19):
                somar_circular(buf, int((base + p) * semicol * TAXA), sanfona(nota_hz(raiz + intv), semicol * 2.2), 0.14)

    # Melodia saltitante de pífano em Ré Mixolídio (D E F# G A B C)
    melodia = [
        # Compasso 0 (D)
        (0, 74, 2), (2, 76, 2), (4, 78, 3), (7, 76, 1), (8, 74, 2), (10, 72, 2), (12, 74, 4),
        # Compasso 1 (C)
        (16, 72, 2), (18, 74, 2), (20, 76, 3), (23, 74, 1), (24, 72, 2), (26, 69, 2), (28, 72, 4),
        # Compasso 2 (G)
        (32, 71, 2), (34, 72, 2), (36, 74, 4), (40, 79, 2), (42, 78, 2), (44, 76, 2), (46, 74, 2),
        # Compasso 3 (D)
        (48, 78, 3), (51, 76, 1), (52, 74, 4), (56, 72, 2), (58, 74, 6),
        # Compasso 4 (D)
        (64, 81, 2), (66, 79, 2), (68, 78, 2), (70, 76, 2), (72, 74, 2), (74, 76, 2), (76, 78, 4),
        # Compasso 5 (C)
        (80, 79, 2), (82, 76, 2), (84, 74, 2), (86, 72, 2), (88, 74, 2), (90, 72, 2), (92, 69, 4),
        # Compasso 6 (A)
        (96, 72, 2), (98, 74, 2), (100, 76, 3), (103, 78, 1), (104, 79, 2), (106, 76, 2), (108, 74, 2), (110, 72, 2),
        # Compasso 7 (D)
        (112, 74, 3), (115, 76, 1), (116, 78, 2), (118, 76, 2), (120, 74, 6),
    ]
    for p, midi, d in melodia:
        somar_circular(buf, int(p * semicol * TAXA), pifano(nota_hz(midi), d * semicol * 0.95), 0.50)

    return buf


def montar_musica_menu() -> np.ndarray:
    """Xote acolhedor do sertão em Sol Mixolídio (96 BPM, 8 compassos 4/4)."""
    bpm = 96.0
    semicol = 60.0 / bpm / 4.0
    passos = 8 * 16
    total = int(round(passos * semicol * TAXA))
    buf = np.zeros(total, dtype=np.float64)

    bumbo = zabumba_bumbo(0.24)
    bacalhau = zabumba_bacalhau()
    tri_ab = triangulo(True)
    tri_fe = triangulo(False)

    # Ritmo de xote (mais calmo e cadenciado)
    for comp in range(8):
        base = comp * 16
        for p, g in [(0, 0.62), (8, 0.54), (10, 0.42)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), bumbo, g)
        for p, g in [(4, 0.34), (12, 0.36)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), bacalhau, g)
        for p in range(0, 16, 2):
            ab = (p % 4 == 2)
            somar_circular(buf, int((base + p) * semicol * TAXA), tri_ab if ab else tri_fe, 0.40)

    # Acordes: G - F - C - G (x2)
    acordes = [43, 41, 48, 43, 43, 41, 45, 43]
    for comp, raiz in enumerate(acordes):
        base = comp * 16
        for p, semi in [(0, 0), (4, 7), (8, 12), (12, 7)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), viola(nota_hz(raiz + semi), semicol * 4.2), 0.38)

    # Melodia calorosa de sanfona
    melodia = [
        (0, 67, 4), (4, 71, 2), (6, 74, 2), (8, 72, 4), (12, 71, 4),
        (16, 69, 4), (20, 72, 2), (22, 69, 2), (24, 67, 4), (28, 65, 4),
        (32, 64, 4), (36, 67, 2), (38, 72, 2), (40, 71, 4), (44, 69, 4),
        (48, 67, 6), (54, 69, 2), (56, 71, 4), (60, 67, 4),
        (64, 74, 4), (68, 72, 2), (70, 71, 2), (72, 69, 4), (76, 67, 4),
        (80, 69, 4), (84, 72, 2), (86, 74, 2), (88, 72, 4), (92, 69, 4),
        (96, 71, 4), (100, 69, 2), (102, 67, 2), (104, 65, 4), (108, 67, 4),
        (112, 67, 12),
    ]
    for p, midi, d in melodia:
        somar_circular(buf, int(p * semicol * TAXA), sanfona(nota_hz(midi), d * semicol * 0.96), 0.44)
        # Terça harmonizada bem suave
        somar_circular(buf, int(p * semicol * TAXA), sanfona(nota_hz(midi - 5), d * semicol * 0.96), 0.16)

    return buf


def montar_musica_por_do_sol() -> np.ndarray:
    """Forró cadenciado em Lá Dórico (104 BPM, 8 compassos 4/4)."""
    bpm = 104.0
    semicol = 60.0 / bpm / 4.0
    passos = 8 * 16
    total = int(round(passos * semicol * TAXA))
    buf = np.zeros(total, dtype=np.float64)

    bumbo = zabumba_bumbo()
    bacalhau = zabumba_bacalhau()
    tri_ab = triangulo(True)
    tri_fe = triangulo(False)

    for comp in range(8):
        base = comp * 16
        for p, g in [(0, 0.68), (6, 0.56), (12, 0.52)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), bumbo, g)
        for p, g in [(4, 0.38), (10, 0.34), (14, 0.30)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), bacalhau, g)
        for p in range(16):
            ab = (p % 4 == 2)
            somar_circular(buf, int((base + p) * semicol * TAXA), tri_ab if ab else tri_fe, 0.48)

    # Acordes: Am - G - F - E7 - Am - G - D - Am
    acordes = [(45, [0, 3, 7]), (43, [0, 4, 7]), (41, [0, 4, 7]), (40, [0, 4, 7]),
               (45, [0, 3, 7]), (43, [0, 4, 7]), (50, [0, 4, 7]), (45, [0, 3, 7])]
    for comp, (raiz, ints) in enumerate(acordes):
        base = comp * 16
        for idx, p in enumerate((0, 4, 8, 12)):
            nota = raiz + ints[idx % len(ints)] + (12 if idx == 2 else 0)
            somar_circular(buf, int((base + p) * semicol * TAXA), viola(nota_hz(nota), semicol * 3.8), 0.38)

    # Melodia de sanfona + pífano alternando
    melodia = [
        (0, 69, 3), (3, 72, 1), (4, 76, 4), (8, 74, 2), (10, 72, 2), (12, 71, 4),
        (16, 71, 3), (19, 74, 1), (20, 76, 4), (24, 74, 2), (26, 71, 2), (28, 69, 4),
        (32, 69, 2), (34, 72, 2), (36, 74, 4), (40, 72, 2), (42, 69, 2), (44, 67, 4),
        (48, 68, 4), (52, 71, 4), (56, 76, 4), (60, 74, 2), (62, 72, 2),
        (64, 76, 3), (67, 74, 1), (68, 72, 4), (72, 71, 2), (74, 69, 2), (76, 72, 4),
        (80, 74, 3), (83, 72, 1), (84, 71, 4), (88, 69, 2), (90, 67, 2), (92, 71, 4),
        (96, 74, 2), (98, 76, 2), (100, 78, 4), (104, 76, 2), (106, 74, 2), (108, 72, 4),
        (112, 71, 2), (114, 69, 2), (116, 69, 10),
    ]
    for p, midi, d in melodia:
        inst = sanfona if p < 64 else pifano
        somar_circular(buf, int(p * semicol * TAXA), inst(nota_hz(midi), d * semicol * 0.94), 0.45)

    return buf


def montar_musica_noite() -> np.ndarray:
    """Xote noturno misterioso do sertão em Mi menor (84 BPM, 8 compassos 4/4)."""
    bpm = 84.0
    semicol = 60.0 / bpm / 4.0
    passos = 8 * 16
    total = int(round(passos * semicol * TAXA))
    buf = np.zeros(total, dtype=np.float64)

    bumbo = zabumba_bumbo(0.28)
    tri_fe = triangulo(False)

    for comp in range(8):
        base = comp * 16
        for p, g in [(0, 0.45), (10, 0.32)]:
            somar_circular(buf, int((base + p) * semicol * TAXA), bumbo, g)
        for p in (4, 12):
            somar_circular(buf, int((base + p) * semicol * TAXA), tri_fe, 0.25)

    # Arpejo contínuo de viola em Mi menor (Em - D - C - B7)
    acordes = [(40, [0, 7, 12, 15]), (38, [0, 7, 12, 16]), (36, [0, 7, 12, 16]), (35, [0, 7, 12, 16]),
               (40, [0, 7, 12, 15]), (43, [0, 7, 12, 16]), (45, [0, 7, 12, 15]), (40, [0, 7, 12, 15])]
    for comp, (raiz, ints) in enumerate(acordes):
        base = comp * 16
        for idx, p in enumerate((0, 2, 4, 6, 8, 10, 12, 14)):
            nota = raiz + ints[idx % len(ints)]
            somar_circular(buf, int((base + p) * semicol * TAXA), viola(nota_hz(nota), semicol * 5.0, brilho=0.994), 0.36)

    # Pífano suave e contemplativo à noite
    melodia = [
        (0, 76, 6), (6, 74, 2), (8, 71, 8),
        (16, 74, 6), (22, 71, 2), (24, 69, 8),
        (32, 72, 6), (38, 71, 2), (40, 67, 8),
        (48, 71, 6), (54, 69, 2), (56, 66, 8),
        (64, 76, 4), (68, 79, 4), (72, 78, 4), (76, 76, 4),
        (80, 74, 6), (86, 76, 2), (88, 71, 8),
        (96, 72, 4), (100, 71, 4), (104, 69, 4), (108, 67, 4),
        (112, 64, 14),
    ]
    for p, midi, d in melodia:
        somar_circular(buf, int(p * semicol * TAXA), pifano(nota_hz(midi), d * semicol * 0.96), 0.38)

    return buf


def gerar_sfx() -> None:
    rng = np.random.default_rng(12345)

    def env_exp(n: int, atk: float = 0.005, dec: float = 10.0) -> np.ndarray:
        t = np.arange(n, dtype=np.float64) / TAXA
        a = np.minimum(1.0, t / max(atk, 1e-4))
        return a * np.exp(-t * dec)

    # 1. pulo (Matuto)
    n = int(0.14 * TAXA)
    t = np.arange(n) / TAXA
    f = 190.0 * (2.6 ** (t / 0.14))
    s = (np.sin(2 * np.pi * np.cumsum(f) / TAXA) * 0.7 + 0.25 * np.sin(4 * np.pi * np.cumsum(f) / TAXA)) * env_exp(n, 0.008, 18.0)
    salvar_wav(os.path.join(PASTA_SFX, "pulo.wav"), s, -6.0)

    # 2. pulo_capivara
    n = int(0.12 * TAXA)
    t = np.arange(n) / TAXA
    f = 300.0 * (2.2 ** (t / 0.12))
    s = np.sin(2 * np.pi * np.cumsum(f) / TAXA) * env_exp(n, 0.006, 22.0)
    salvar_wav(os.path.join(PASTA_SFX, "pulo_capivara.wav"), s, -6.0)

    # 3. morte (descida de pífano + baque de zabumba)
    n = int(0.48 * TAXA)
    t = np.arange(n) / TAXA
    f = 460.0 * (0.28 ** (t / 0.48))
    s = np.sin(2 * np.pi * np.cumsum(f) / TAXA) * env_exp(n, 0.01, 5.5) * 0.65
    b = zabumba_bumbo(0.24)
    s[:len(b)] += b * 0.55
    salvar_wav(os.path.join(PASTA_SFX, "morte.wav"), s, -4.0)

    # 4. facao (corte metálico rápido)
    n = int(0.16 * TAXA)
    t = np.arange(n) / TAXA
    ruido = rng.normal(0.0, 1.0, n)
    # Filtro passa-alta simples para chiado metálico
    chiado = np.diff(ruido, prepend=0.0)
    metal = np.sin(2 * np.pi * (2400.0 * (0.45 ** (t / 0.16))) * t) * 0.35
    s = (chiado * 0.45 + metal) * env_exp(n, 0.004, 24.0)
    salvar_wav(os.path.join(PASTA_SFX, "facao.wav"), s, -4.5)

    # 5. arremesso (whoosh)
    n = int(0.18 * TAXA)
    t = np.arange(n) / TAXA
    f = 420.0 * (0.4 ** (t / 0.18))
    ruido = np.convolve(rng.normal(0, 1, n), np.ones(8) / 8.0, mode="same")
    s = (np.sin(2 * np.pi * np.cumsum(f) / TAXA) * 0.5 + ruido * 0.5) * env_exp(n, 0.015, 16.0)
    salvar_wav(os.path.join(PASTA_SFX, "arremesso.wav"), s, -6.0)

    # 6. pegar (estalo seco de madeira)
    n = int(0.08 * TAXA)
    t = np.arange(n) / TAXA
    s = (np.sin(2 * np.pi * (320.0 + 240.0 * t / 0.08) * t) + 0.3 * rng.normal(0, 1, n)) * env_exp(n, 0.002, 42.0)
    salvar_wav(os.path.join(PASTA_SFX, "pegar.wav"), s, -6.0)

    # 7. golpe (impacto de inimigo/mato)
    s = zabumba_bumbo(0.20) * 0.85
    b = zabumba_bacalhau(0.08)
    s[:len(b)] += b * 0.75
    salvar_wav(os.path.join(PASTA_SFX, "golpe.wav"), s, -3.5)

    # 8. espinho (disparo seco)
    n = int(0.07 * TAXA)
    t = np.arange(n) / TAXA
    s = (np.sin(2 * np.pi * 1150.0 * np.exp(-t * 15.0) * t) * 0.4 + np.diff(rng.normal(0, 1, n), prepend=0) * 0.45) * env_exp(n, 0.002, 50.0)
    salvar_wav(os.path.join(PASTA_SFX, "espinho.wav"), s, -7.0)

    # 9. agua (respingo borbulhante)
    n = int(0.32 * TAXA)
    t = np.arange(n) / TAXA
    ruido = np.convolve(rng.normal(0, 1, n), np.ones(10) / 10.0, mode="same")
    bolha = np.sin(2 * np.pi * (280.0 + 220.0 * np.sin(2 * np.pi * 14.0 * t)) * t) * 0.4
    s = (ruido * 0.75 + bolha) * env_exp(n, 0.01, 9.0)
    salvar_wav(os.path.join(PASTA_SFX, "agua.wav"), s, -5.0)

    # 10. botao (clique de pedra/madeira)
    n = int(0.065 * TAXA)
    t = np.arange(n) / TAXA
    s = (np.sin(2 * np.pi * 920.0 * t) * 0.6 + np.sin(2 * np.pi * 1480.0 * t) * 0.4) * env_exp(n, 0.002, 55.0)
    salvar_wav(os.path.join(PASTA_SFX, "botao.wav"), s, -5.5)

    # 11. porteira (ranger grave de madeira)
    n = int(0.42 * TAXA)
    t = np.arange(n) / TAXA
    ruido = np.convolve(rng.normal(0, 1, n), np.ones(24) / 24.0, mode="same")
    grave = np.sin(2 * np.pi * (82.0 - 18.0 * t / 0.42) * t) * 0.65
    s = (grave + ruido * 0.55) * env_exp(n, 0.02, 4.5)
    salvar_wav(os.path.join(PASTA_SFX, "porteira.wav"), s, -5.0)

    # 12. chegada (fanfarra nordestina curta: acorde de sanfona + pífano + triângulo!)
    n = int(0.95 * TAXA)
    s = np.zeros(n, dtype=np.float64)
    notas = [(0.0, 74, 0.14), (0.11, 78, 0.14), (0.22, 81, 0.16), (0.35, 86, 0.55)]
    for ini, midi, dur in notas:
        idx = int(ini * TAXA)
        p = pifano(nota_hz(midi), dur)
        s[idx:min(n, idx + len(p))] += p[:max(0, n - idx)] * 0.55
    # Acorde de Ré maior na sanfona no final
    idx = int(0.35 * TAXA)
    for midi in (62, 66, 69, 74):
        ac = sanfona(nota_hz(midi), 0.56)
        s[idx:min(n, idx + len(ac))] += ac[:max(0, n - idx)] * 0.28
    tri = triangulo(True)
    s[idx:min(n, idx + len(tri))] += tri[:max(0, n - idx)] * 0.5
    salvar_wav(os.path.join(PASTA_SFX, "chegada.wav"), s, -3.5)

    # 13. ui_mover (risquinho sutil de lápis)
    n = int(0.045 * TAXA)
    ruido = np.diff(rng.normal(0, 1, n), prepend=0.0)
    s = ruido * env_exp(n, 0.004, 70.0)
    salvar_wav(os.path.join(PASTA_SFX, "ui_mover.wav"), s, -12.0)

    # 14. ui_ok (toque suave de viola + triângulo)
    v = viola(nota_hz(74), 0.14)
    tri = triangulo(False)
    v[:len(tri)] += tri * 0.35
    salvar_wav(os.path.join(PASTA_SFX, "ui_ok.wav"), v, -7.5)


def main() -> None:
    print("Gerando músicas do sertão...")
    salvar_wav(os.path.join(PASTA_MUSICAS, "menu.wav"), montar_musica_menu(), -6.0)
    salvar_wav(os.path.join(PASTA_MUSICAS, "manha.wav"), montar_musica_manha(), -6.0)
    salvar_wav(os.path.join(PASTA_MUSICAS, "por_do_sol.wav"), montar_musica_por_do_sol(), -6.0)
    salvar_wav(os.path.join(PASTA_MUSICAS, "noite.wav"), montar_musica_noite(), -6.5)
    print("Gerando efeitos sonoros...")
    gerar_sfx()
    print("Áudio gerado com sucesso!")


if __name__ == "__main__":
    main()
