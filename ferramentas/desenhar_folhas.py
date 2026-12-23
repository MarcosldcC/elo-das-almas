"""Redesenha as folhas das árvores com nervuras e luz própria. Uso: python3 ferramentas/desenhar_folhas.py"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PASTA = 'modelos/natureza/'
S = 2


def folha(d, x, y, tam, ang, luz, largura, lobos):
    t = np.linspace(0, 1, 26); perfil = np.sin(np.pi * t ** .8) * largura * (1 + lobos * .32 * np.sin(t * np.pi * 7))
    c, s = np.cos(ang), np.sin(ang)
    def p(u, v): return (x + (u * c - v * s) * tam, y + (u * s + v * c) * tam)
    cima = [p(a - .5, b) for a, b in zip(t, perfil)]; baixo = [p(a - .5, -b) for a, b in zip(t, perfil)]
    g = lambda k: tuple([int(np.clip(luz * k, 0, 1) * 255)] * 3) + (255,)
    d.polygon(cima + baixo[::-1], fill=g(.62)); 
    d.polygon([p((a - .5) * .93, b * .86) for a, b in zip(t, perfil)] + [p((a - .5) * .93, 0) for a in t[::-1]], fill=g(1.0))
    d.polygon([p((a - .5) * .93, -b * .86) for a, b in zip(t, perfil)] + [p((a - .5) * .93, 0) for a in t[::-1]], fill=g(.82))
    e = max(int(tam * .028), 1); d.line([p(-.5, 0), p(.47, 0)], fill=g(1.25), width=e)
    for k in np.linspace(.2, .8, 5):
        b = np.interp(k, t, perfil) * .75
        for l in (1, -1): d.line([p(k - .5, 0), p(k - .5 + .1, l * b)], fill=g(1.15), width=max(e // 2, 1))


def ramo(nome, n, tam, largura, lobos, semente):
    r = np.random.default_rng(semente); L = 1024 * S; im = Image.new('RGBA', (L, L), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for _ in range(9):
        a = r.uniform(0, 6.28); d.line([(L / 2, L / 2), (L / 2 + np.cos(a) * L * .38, L / 2 + np.sin(a) * L * .38)], fill=(60, 60, 60, 255), width=7)
    for i in range(n):
        f = i / n; q = np.sqrt(r.uniform(0, 1)) * .4 * (1.02 - .25 * f); a = r.uniform(0, 6.28)
        x, y = L * (.5 + q * np.cos(a)), L * (.5 + q * np.sin(a)); k = r.uniform(*tam) * S
        folha(d, x, y, k, a + r.normal(0, .55), (.42 + .5 * f) * r.uniform(.85, 1.12), largura, lobos)
    salvar(im, nome)


def agulhas(nome):
    molde = Image.open(PASTA + nome + '.png').convert('RGBA'); L = 1024 * S; m = np.asarray(molde.getchannel('A').resize((L, L))) > 128
    r = np.random.default_rng(5); im = Image.new('RGBA', (L, L), (0, 0, 0, 0)); d = ImageDraw.Draw(im); ys = np.where(m.any(1))[0]; topo, base = ys[0], ys[-1]
    dentro = lambda x, y: 0 <= int(x) < L and 0 <= int(y) < L and m[int(y), int(x)]
    for camada in range(3):
        for y0 in np.linspace(base, topo + 20, 46):
            for lado in (-1, 1):
                x, y = L / 2 + r.normal(0, 8), y0 + r.normal(0, 14); ang = -np.pi / 2 + lado * r.uniform(.85, 1.25); passo = 9 * S; n = 0
                while dentro(x, y) and n < 90:
                    x2, y2 = x + np.cos(ang) * passo, y + np.sin(ang) * passo; ang += lado * .012 + r.normal(0, .03)
                    d.line([(x, y), (x2, y2)], fill=(92, 78, 70, 255), width=5)
                    luz = (.34 + .27 * camada) * r.uniform(.8, 1.2)
                    for l in (-1, 1):
                        for j in range(2):
                            t = ang + l * r.uniform(.45, .95); k = r.uniform(26, 46) * S * (1 - n / 220); g = int(np.clip(luz * r.uniform(.8, 1.25), 0, 1) * 255)
                            d.line([(x + r.normal(0, 4), y + r.normal(0, 4)), (x + np.cos(t) * k, y + np.sin(t) * k)], fill=(g, g, g, 255), width=r.integers(4, 7))
                    x, y = x2, y2; n += 1
    salvar(im, nome)


def salvar(im, nome):
    a = np.asarray(im).astype(float); borrado = np.asarray(im.filter(ImageFilter.GaussianBlur(14))).astype(float)
    # Preenche o fundo com a cor vizinha: evita halo escuro nas bordas.
    fundo = borrado[..., :3] / np.maximum(borrado[..., 3:] / 255, .02); a[..., :3] = np.where(a[..., 3:] > 0, a[..., :3], np.clip(fundo, 90, 200))
    Image.fromarray(a.astype('uint8')).resize((1024, 1024), Image.LANCZOS).save(PASTA + nome + '.png')


ramo('Leaves_NormalTree_C', 120, (120, 190), .27, 1.0, 1)
ramo('Leaves_TwistedTree_C', 170, (80, 135), .23, 0.4, 2)
ramo('Leaves_Birch_C', 190, (75, 120), .3, 0.15, 3)
ramo('Leaves_GiantPine_C', 150, (90, 150), .22, 0.6, 4)
agulhas('Leaf_Pine_C')
