#!/usr/bin/env python3
"""Simulação simples da economia proposta no plano novo do Da Pelada ao Rei.

Mundos: Várzea 1-7, Estádio 8-15, Noite europeia 16-23, Final da Copa 24-30 (Pelé = 30).
Só a Várzea tem chegada própria (fila do portão). Os outros mundos só recebem quem sobe
(dois do topo do mundo de baixo viram o 1º do mundo de cima) ou quem é contratado na loja.

Uso: python3 tools/sim/simular_mundos.py [ativo|casual|ambos|--ci]
Os números vêm de data/economia.json.
"""
import math, sys, json

import os
_RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
with open(os.path.join(_RAIZ, 'data', 'economia.json'), encoding='utf-8') as _f:
    P = json.load(_f)
P['mundos'] = [tuple(m) for m in P['mundos']]
P['nivel_chegada_custo'] = {int(k): v for k, v in P['nivel_chegada_custo'].items()}
P['nivel_chegada_req'] = {int(k): v for k, v in P['nivel_chegada_req'].items()}

def cache(t): return P['cache_t1'] * P['cache_fator'] ** (t - 1)
def mundo_de(t):
    for i, (a, b) in enumerate(P['mundos']):
        if a <= t <= b: return i
def eq(t): return 2 ** (t - 1)
def preco_loja(t, n):
    compra = P.get('loja_compra_mundo', [P['loja_preco_compra']] * 4)[mundo_de(t)]
    return P['loja_preco_base'] * P['loja_preco_fator'] ** (t - 1) * compra ** n

class Jogo:
    def __init__(s):
        s.t = 0.0; s.moedas = 0.0
        s.campo = [dict() for _ in P['mundos']]      # mundo -> {nivel: qtd}
        s.espera = [0 for _ in P['mundos']]           # quem subiu mas não coube
        s.fila = 0; s.cron = 0.0
        s.up = dict(chegada=0, nivel=1, vagas=P['vagas_ini'], fila=P['fila_ini'], vaq=0)
        s.comprados = {}; s.melhor = 0; s.primeira = {}; s.chegadas = 0
        s.subidas = {}   # quantas vezes chegou em cada mundo
        s.juncoes = {}   # quantas vezes juntou cada nível (Entrosamento)
        s.jcima = {}; s.peneiras_cima = 0  # barra da Peneira de cada mundo de cima
        s.add(0, 1); s.add(0, 1)   # começa com dois moleques: 1ª junção em 3 s
    def ocupado(s, m): return sum(s.campo[m].values())
    def add(s, m, t):
        s.campo[m][t] = s.campo[m].get(t, 0) + 1
        if t > s.melhor: s.melhor = t
        if t not in s.primeira: s.primeira[t] = s.t
    def melhor_mundo(s, m):
        a, b = P['mundos'][m]
        ts = [t for t, q in s.campo[m].items() if q] + [t for t in s.primeira if a <= t <= b]
        return max(ts) if ts else 0
    def mult_nivel(s, t):
        n = s.juncoes.get(t, 0)
        return P['entrosa_fator'] ** sum(1 for m in P['entrosa_marcos'] if n >= m)
    def renda(s):
        mundos = sum(1 for (a, b) in P['mundos'][1:] if a in s.primeira)
        mult = P['vaq_fator_efeito'] ** s.up['vaq'] * P['festa_mundo'] ** mundos
        return mult * sum(cache(t) * q * s.mult_nivel(t) for c in s.campo for t, q in c.items())
    def juntar(s):
        mudou = True
        while mudou:
            mudou = False
            for m, (a, b) in enumerate(P['mundos']):
                for t in sorted(s.campo[m]):
                    if s.campo[m].get(t, 0) >= 2:
                        s.campo[m][t] -= 2
                        s.juncoes[t] = s.juncoes.get(t, 0) + 1
                        if m > 0:
                            # Peneira dos mundos de cima: enche com as junções feitas lá
                            s.jcima[m] = s.jcima.get(m, 0) + 1
                            bm = s.melhor_mundo(m)
                            if s.jcima[m] >= P['peneira_cima_meta'] and bm >= a + 2:
                                s.jcima[m] = 0
                                s.peneiras_cima += 1
                                s.add(m, min(a + P['peneira_cima_premio'], bm - 1))
                        if t < b: s.add(m, t + 1)
                        elif m + 1 < len(P['mundos']):
                            s.subidas.setdefault(m + 1, []).append(s.t)
                            s.espera[m + 1] += 1
                        mudou = True
                        break
            for m in range(1, len(P['mundos'])):
                while s.espera[m] and s.ocupado(m) < s.up['vagas']:
                    s.espera[m] -= 1; s.add(m, P['mundos'][m][0])
    # ---- compras
    def opcoes(s):
        r = []; renda = max(s.renda(), 1e-9)
        lv = s.up['chegada']
        intervalo = P['chegada_s'][lv]
        taxa_eq = eq(s.up['nivel']) / intervalo
        # valor de uma moeda em "boleiros nível 1": pela melhor compra da loja disponível
        melhor_loja = None
        for m, (a, b) in enumerate(P['mundos']):
            bm = s.melhor_mundo(m)
            if not bm: continue
            if m == 0 and 8 not in s.primeira: continue   # a loja da Várzea abre na 1ª subida
            topo = bm - P['loja_distancia']
            for t in range(a, topo + 1):
                n = s.comprados.get(t, 0)
                preco = preco_loja(t, n)
                if s.ocupado(m) < s.up['vagas']:
                    r.append(('loja', t, preco, eq(t) / 900.0))
                    if melhor_loja is None or eq(t) / preco > melhor_loja: melhor_loja = eq(t) / preco
        if lv + 1 < len(P['chegada_s']) and s.melhor >= P['chegada_req'][lv + 1]:
            ganho = eq(s.up['nivel']) * (1 / P['chegada_s'][lv + 1] - 1 / intervalo)
            r.append(('chegada', None, P['chegada_custo'][lv + 1], ganho))
        nv = s.up['nivel'] + 1
        if nv in P['nivel_chegada_custo'] and s.melhor >= P['nivel_chegada_req'][nv]:
            r.append(('nivel', None, P['nivel_chegada_custo'][nv], taxa_eq))
        if s.up['vagas'] < P['vagas_max']:
            c = P['vagas_custo_base'] * P['vagas_custo_fator'] ** (s.up['vagas'] - P['vagas_ini'])
            r.append(('vagas', None, c, taxa_eq * 0.5 if s.ocupado(0) >= s.up['vagas'] - 1 else taxa_eq * 0.05))
        if s.up['fila'] < P['fila_max']:
            c = P['fila_custo_base'] * P['fila_custo_fator'] ** (s.up['fila'] - P['fila_ini'])
            r.append(('fila', None, c, taxa_eq * (0.15 if s.casual else 0.01)))
        c = P['vaq_custo_base'] * P['vaq_custo_fator'] ** s.up['vaq']
        vpm = melhor_loja if melhor_loja else 1 / (P['loja_preco_base'] * 4)
        r.append(('vaq', None, c, renda * (P['vaq_fator_efeito'] - 1) * vpm))
        return r
    def comprar(s):
        for _ in range(50):
            ops = [o for o in s.opcoes() if o[3] > 0]
            if not ops: return
            melhor = min(ops, key=lambda o: o[2] / o[3])
            if melhor[2] > s.moedas:
                # espera juntar, a não ser que algo barato seja quase tão bom
                ok = [o for o in ops if o[2] <= s.moedas and o[2] / o[3] <= 1.6 * melhor[2] / melhor[3]]
                if not ok: return
                melhor = min(ok, key=lambda o: o[2] / o[3])
            tipo, t, preco, _ = melhor
            s.moedas -= preco
            if tipo == 'loja':
                s.comprados[t] = s.comprados.get(t, 0) + 1; s.add(mundo_de(t), t)
            elif tipo == 'chegada': s.up['chegada'] += 1
            elif tipo == 'nivel': s.up['nivel'] += 1
            elif tipo == 'vagas': s.up['vagas'] += 1
            elif tipo == 'fila': s.up['fila'] += 1
            elif tipo == 'vaq': s.up['vaq'] += 1
            s.juntar()
    # ---- tempo
    def passo(s, dt, online):
        s.t += dt
        intervalo = P['chegada_s'][s.up['chegada']]
        s.cron += dt
        while s.cron >= intervalo:
            s.cron -= intervalo
            if s.fila < s.up['fila']: s.fila += 1
        if online:
            s.moedas += s.renda() * dt
            while s.fila and s.ocupado(0) < s.up['vagas']:
                s.fila -= 1; s.chegadas += 1; s.add(0, s.up['nivel'])
                if s.chegadas % P['peneira_meta'] == 0:
                    bm = s.melhor_mundo(0)
                    s.add(0, max(s.up['nivel'], min(bm - P['peneira_premio'], 7)))
            s.juntar(); s.comprar()
        elif online is False:
            s.moedas += s.renda() * dt * P['offline_taxa']

def rodar(perfil, limite_dias=21):
    g = Jogo(); g.casual = perfil == 'casual'
    # 4 sessões por dia (média de idle games: 5,3 sessões de ~8 min), a 1ª na hora da instalação
    sessoes = [(0, 10 * 60), (4.5 * 3600, 8 * 60), (10 * 3600, 8 * 60), (14 * 3600, 8 * 60)]
    dt = 1.0; fim = limite_dias * 86400
    ultimo_on = 0.0
    while g.t < fim and 30 not in g.primeira:
        if perfil == 'ativo':
            # 2 h por dia jogando ativo de verdade (o resto do dia offline)
            dia = g.t % 86400
            online = dia < 2 * 3600 if g.t >= 3600 * 2 else True
        else:
            dia = g.t % 86400
            online = any(a <= dia < a + d for a, d in sessoes)
        if online:
            if g.t - ultimo_on > dt * 1.5 and ultimo_on > 0:
                # voltou: "enquanto você estava fora" (taxa e teto)
                pass
            ultimo_on = g.t
            g.passo(dt, True)
        else:
            # pula rápido pelo período offline, respeitando o teto de horas
            ate = g.t
            # avança até a próxima sessão em blocos de 60 s
            g.passo(60.0, False) if (g.t - ultimo_on) < P['offline_horas'] * 3600 else g.passo(60.0, None)
    return g

def fmt(s):
    if s < 3600: return f"{s/60:.0f} min"
    if s < 86400: return f"{s/3600:.1f} h"
    return f"{s/86400:.1f} dias"

def marcos(g):
    sub = g.subidas
    def pega(m, i):
        ts = sub.get(m, []); return fmt(ts[i]) if len(ts) > i else '-'
    return dict(n7=fmt(g.primeira.get(7, 1e9)), sub2_1=pega(1, 0), sub2_2=pega(1, 1), sub2_3=pega(1, 2),
                n15=fmt(g.primeira.get(15, 1e9)), sub3_1=pega(2, 0), n23=fmt(g.primeira.get(23, 1e9)),
                sub4_1=pega(3, 0), pele=fmt(g.primeira.get(30, 1e9)))

def checar_ci():
    """Roda os dois perfis e falha (saída 1) se algum marco ficar fora de alvos_ci."""
    falhas = 0
    for pf, alvos in P['alvos_ci'].items():
        if pf.startswith('_'):
            continue
        g = rodar(pf, 21)
        tempos = {'n7': g.primeira.get(7, 1e9), 'pele': g.primeira.get(30, 1e9),
                  'sub2_1': (g.subidas.get(1) or [1e9])[0]}
        for k, (a, b) in alvos.items():
            v = tempos[k]
            ok = a <= v <= b
            falhas += 0 if ok else 1
            print(f"{'ok  ' if ok else 'FORA'} {pf:6s} {k:7s} {fmt(v):>10s}  (alvo {fmt(a)} a {fmt(b)})")
    return falhas

if __name__ == '__main__' and len(sys.argv) > 1 and sys.argv[1] == '--ci':
    sys.exit(1 if checar_ci() else 0)

if __name__ == '__main__' and len(sys.argv) > 2 and sys.argv[1] == 'json':
    P.update(json.loads(sys.argv[2]))
    for pf in ['ativo', 'casual']:
        print(pf, marcos(rodar(pf)))
    sys.exit(0)

if __name__ == '__main__':
    perfis = ['ativo', 'casual'] if len(sys.argv) < 2 or sys.argv[1] == 'ambos' else [sys.argv[1]]
    for pf in perfis:
        g = rodar(pf)
        print(f"== {pf}")
        for t in sorted(g.primeira):
            print(f"  nível {t:2d}: {fmt(g.primeira[t])}")
        for m, ts in sorted(g.subidas.items()):
            print(f"  subidas ao mundo {m+1}: " + ", ".join(fmt(x) for x in ts[:6]) + f" (total {len(ts)})")
        print('  melhorias', g.up, 'comprados', dict(sorted(g.comprados.items())))
