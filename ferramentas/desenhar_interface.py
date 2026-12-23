"""Desenha as peças da interface (couro e ouro). Uso: python3 ferramentas/desenhar_interface.py"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as borrar

S = 3  # desenha maior e reduz, para as bordas ficarem lisas
FORA = 'texturas/ui/'
OURO = [(0, '1d0f06'), (.22, '5a3512'), (.45, 'a06a24'), (.66, 'd6a549'), (.84, 'f6da8c'), (1, 'fff7d6')]
COURO = np.asarray(Image.open('texturas/mundo/leather_color.jpg').convert('L').resize((900, 900))).astype(float)
COURO = (COURO - COURO.mean()) / COURO.std()


def cor(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def rampa(v, pontos):
    x = [p[0] for p in pontos]; c = np.array([cor(p[1]) for p in pontos])
    return np.stack([np.interp(v, x, c[:, i]) for i in range(3)], -1)


class Tela:
    def __init__(s, l, a): s.l, s.a = l, a; s.img = np.zeros((a * S, l * S, 4))

    def mascara(s, desenho):
        m = Image.new('L', (s.l * S, s.a * S), 0); desenho(ImageDraw.Draw(m)); return np.asarray(m) > 127

    def por(s, rgb, alfa):
        alfa = np.clip(alfa, 0, 1)[..., None]; rgb = np.broadcast_to(np.asarray(rgb, float), s.img.shape[:2] + (3,))
        a0 = s.img[..., 3:]; a = alfa + a0 * (1 - alfa)
        s.img[..., :3] = np.where(a > 0, (rgb * alfa + s.img[..., :3] * a0 * (1 - alfa)) / np.maximum(a, 1e-6), 0); s.img[..., 3:] = a

    def sombra(s, m, raio=5, forca=.6, dy=2):
        s.por((8, 3, 6), borrar(np.roll(m.astype(float), dy * S, 0), raio * S) * forca)

    def relevo(s, m, largura, pontos=OURO, contorno=1.3, textura=.04):
        """Metal ou esmalte arredondado: a altura cresce da borda para dentro."""
        if contorno: s.por(cor('140a06'), borrar((edt(~m) < contorno * S).astype(float), .6))
        d = np.clip(edt(m) / (largura * S), 0, 1); h = np.sqrt(1 - (1 - d) ** 2) * largura * S
        h = borrar(h, .5 * S); gy, gx = np.gradient(h); n = np.sqrt(gx ** 2 + gy ** 2 + 1)
        luz = (gx * -.45 + gy * -.75 + .5) / n * -1
        luz = ((-gx * -.45) + (-gy * -.75) + .55) / n
        v = np.clip(.5 + (luz - .5) * .62, 0, 1)
        v += np.random.default_rng(3).normal(size=v.shape) * textura * .5
        s.por(rampa(np.clip(v, 0, 1), pontos), borrar(m.astype(float), .5))

    def couro(s, m, escuro='2a0d12', claro='5c1d22', borda=26, alfa=.95):
        h, l = m.shape; t = np.tile(COURO, (h // 900 + 1, l // 900 + 1))[:h, :l]
        b = np.clip(edt(m) / (borda * S), 0, 1); v = np.clip(.12 + b * .5 + t * .11, 0, 1)[..., None]
        s.por(cor(escuro) * (1 - v) + cor(claro) * v, m * alfa)

    def salvar(s, nome):
        a = s.img.copy(); a[..., 3] *= 255; pm = a.copy(); pm[..., :3] *= a[..., 3:] / 255
        im = Image.fromarray(np.clip(pm, 0, 255).astype('uint8'), 'RGBA').resize((s.l, s.a), Image.BOX)
        o = np.asarray(im).astype(float); k = o[..., 3:] / 255; o[..., :3] = np.where(k > 0, o[..., :3] / np.maximum(k, 1e-3), 0)
        Image.fromarray(np.clip(o, 0, 255).astype('uint8'), 'RGBA').save(FORA + nome + '.png')


def ret(x0, y0, x1, y1, r=0, corte=0):
    def f(d):
        if corte:
            c = corte
            d.polygon([(x * S, y * S) for x, y in [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]], fill=255)
        else: d.rounded_rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], r * S, fill=255)
    return f


def discos(ps): return lambda d: [d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=255) for x, y, r in ps]


def losangos(ps): return lambda d: [d.polygon([((x + a) * S, (y + b) * S) for a, b in ((0, -r), (r * k, 0), (0, r), (-r * k, 0))], fill=255) for x, y, r, k in ps]


def voluta(cx, cy, r, sx, sy, espessura=2.6, voltas=1.35):
    """Arabesco em espiral, espelhado por sx/sy."""
    def f(d):
        for i in range(260):
            t = i / 259; a = t * voltas * 2 * np.pi; q = r * (1 - t * .86); e = espessura * (1 - .55 * t)
            x, y = cx + sx * (np.cos(a) * q - r), cy + sy * (np.sin(a) * q)
            d.ellipse([(x - e) * S, (y - e) * S, (x + e) * S, (y + e) * S], fill=255)
    return f


def moldura(nome, l, a, borda=7, corte=12, ornamento=True, escuro='23090e', claro='56191f', alfa=.94):
    t = Tela(l, a); g = 9
    fora = t.mascara(ret(g, g, l - g, a - g, corte=corte)); dentro = t.mascara(ret(g + borda, g + borda, l - g - borda, a - g - borda, corte=corte - 2))
    t.sombra(fora); t.couro(fora, escuro, claro, alfa=alfa); t.relevo(fora & ~dentro, borda / 2)
    f2 = t.mascara(ret(g + borda + 5, g + borda + 5, l - g - borda - 5, a - g - borda - 5, corte=corte - 3))
    t.por(cor('d6a549'), ((f2 & (edt(f2) < 1.1 * S)) * .55))
    if ornamento:
        for sx, x in ((1, g + 4), (-1, l - g - 4)):
            for sy, y in ((1, g + 4), (-1, a - g - 4)):
                m = t.mascara(voluta(x + sx * 38, y + sy * 13, 10, sx, sy)) | t.mascara(voluta(x + sx * 13, y + sy * 38, 10, sx, -sy, 2.4))
                t.relevo(m, 2.6, contorno=1.6); t.relevo(t.mascara(losangos([(x + sx * 7, y + sy * 7, 13, 1)])), 6)
                t.relevo(t.mascara(losangos([(x + sx * 7, y + sy * 7, 5.5, 1)])), 5, RUBI, .8)
    t.salvar(nome)


RUBI = [(0, '22030a'), (.35, '7d0f22'), (.6, 'd0303f'), (.85, 'ff8f86'), (1, 'ffe9e0')]
SAFIRA = [(0, '06132e'), (.35, '184a8c'), (.6, '3f8fe0'), (.85, 'a5dcff'), (1, 'f2fcff')]
AMBAR = [(0, '2b1202'), (.35, '8f4a0c'), (.6, 'e08f24'), (.85, 'ffd77a'), (1, 'fffbe3')]
ACO = [(0, '14161c'), (.35, '4b515e'), (.6, '98a1b0'), (.85, 'dfe6ee'), (1, 'ffffff')]
MADEIRA = [(0, '1a0c06'), (.35, '4a2814'), (.6, '7d4a26'), (.85, 'b98150'), (1, 'e6bd8a')]
ROXO = [(0, '14062b'), (.35, '4a2390'), (.6, '8a5be0'), (.85, 'd3bbff'), (1, 'ffffff')]
OSSO = [(0, '2a2019'), (.35, '7f6d58'), (.6, 'c9b796'), (.85, 'f1e6cc'), (1, 'ffffff')]

np.random.seed(1)
moldura('painel', 220, 220)
moldura('painel_simples', 120, 120, borda=5, corte=9, ornamento=False)


def faixa(nome, l, a, escuro='1c0c10', claro='3d1a1c'):
    t = Tela(l, a); m = a / 2; p = 30
    def corpo(q): return lambda d: d.polygon([(x * S, y * S) for x, y in [(p + q, 14 + q), (l - p - q, 14 + q), (l - 10 - q * 1.6, m), (l - p - q, a - 14 - q), (p + q, a - 14 - q), (10 + q * 1.6, m)]], fill=255)
    f, i = t.mascara(corpo(0)), t.mascara(corpo(5)); t.sombra(f); t.couro(f, escuro, claro, 18, .95); t.relevo(f & ~i, 2.5)
    for sx, x in ((1, 40), (-1, l - 40)):
        for sy, y in ((1, 14), (-1, a - 14)):
            t.relevo(t.mascara(voluta(x + sx * 24, y, 9, sx, -sy, 2.4)), 2.4, contorno=1.4)
        t.relevo(t.mascara(losangos([(x - sx * 28, m, 11, .8)])), 6); t.relevo(t.mascara(losangos([(x - sx * 28, m, 5, .8)])), 4, RUBI, .6)
    t.salvar(nome)


faixa('faixa', 260, 84)

# retrato, escudo do nível, espaços
t = Tela(148, 148); f = t.mascara(ret(6, 6, 142, 142, 10)); i = t.mascara(ret(17, 17, 131, 131, 5)); t.sombra(f & ~i); t.relevo(f & ~i, 5.5)
j = t.mascara(ret(20, 20, 128, 128, 4)); t.relevo(i & ~j, 1.5, MADEIRA, 0)
for x in (12, 136):
    for y in (12, 136): t.relevo(t.mascara(losangos([(x, y, 14, 1)])), 7); t.relevo(t.mascara(losangos([(x, y, 6, 1)])), 5, RUBI, .8)
t.salvar('retrato')
t = Tela(148, 148); t.couro(t.mascara(ret(12, 12, 136, 136, 6)), '22130f', '7a4a34', 60, 1); t.salvar('retrato_fundo')
t = Tela(96, 46); e = lambda q: (lambda d: d.polygon([(x * S, y * S) for x, y in [(6 + q, 5 + q), (90 - q, 5 + q), (90 - q, 26), (48, 43 - q), (6 + q, 26)]], fill=255))
f, i = t.mascara(e(0)), t.mascara(e(4)); t.sombra(f, 3); t.couro(f, '3a0d13', '7d2329', 12, 1); t.relevo(f & ~i, 2.2); t.salvar('escudo')
for nome, ac, cl in (('espaco', '150a0c', '34191a'), ('espaco_ativo', '3a1a10', '7a4020')):
    t = Tela(84, 84); f = t.mascara(ret(6, 6, 78, 78, 7)); i = t.mascara(ret(12, 12, 72, 72, 4)); t.sombra(f, 3); t.couro(f, ac, cl, 20, .96)
    t.relevo(f & ~i, 3, OURO if nome == 'espaco_ativo' else MADEIRA)
    if nome == 'espaco_ativo': t.por(cor('ffcf6a'), borrar((i & (edt(i) < 5 * S)).astype(float), 2 * S) * .5)
    else: t.por(cor('c9964a'), (i & (edt(i) < 1 * S)) * .7)
    t.salvar(nome)
t = Tela(38, 30); f = t.mascara(ret(3, 3, 35, 26, 5)); i = t.mascara(ret(6, 6, 32, 23, 3)); t.sombra(f, 2, .5, 1); t.couro(f, '2a1210', '4d2520', 8, 1); t.relevo(f & ~i, 1.6); t.salvar('tecla')

# barras: moldura esticável e recheio em cinza, tingido no jogo
for nome, a in (('barra', 34), ('barra_fina', 24)):
    t = Tela(90, a); f = t.mascara(ret(3, 3, 87, a - 3, 7)); i = t.mascara(ret(7, 7, 83, a - 7, 4)); t.sombra(f, 2, .5, 1); t.por(cor('12070a'), f); t.relevo(f & ~i, 2.2); t.salvar(nome)
    b = Tela(40, a - 14); y = np.linspace(0, 1, b.a * S)[:, None] * np.ones((1, b.l * S))
    v = np.where(y < .45, 1.0 - y * .5, .62 - (y - .45) * .35) + np.where((y > .08) & (y < .22), .16, 0)
    b.por(np.repeat(np.clip(v * 235, 0, 255)[..., None], 3, -1), b.mascara(ret(0, 0, 40, a - 14, 3)).astype(float)); b.salvar(nome + '_cheia')

# botões de pergaminho
for nome, k in (('botao', 1.), ('botao_foco', 1.16), ('botao_fundo', .8)):
    t = Tela(110, 54); f = t.mascara(ret(5, 5, 105, 48, corte=7)); i = t.mascara(ret(10, 10, 100, 43, corte=5)); t.sombra(f, 3)
    h, l = f.shape; x = COURO[:h, :l] * .05; y = np.linspace(1.05, .82, h)[:, None]
    t.por(np.clip(cor('d9b877') * (y[..., None] + x[..., None]) * k, 0, 255), f); t.relevo(f & ~i, 2.6)
    t.por(cor('6b4318'), (i & (edt(i) < 1.2 * S)) * .55); t.salvar(nome)

# aro do mapa
n = 280; t = Tela(n, n); c = n / 2; f = t.mascara(discos([(c, c, 128)])); i = t.mascara(discos([(c, c, 105)])); aro = f & ~i
t.sombra(aro, 4); t.relevo(aro, 11.5)
an = np.arctan2(*np.mgrid[-c:c:1 / S, -c:c:1 / S][:2]); an = an[:n * S, :n * S]
rr = np.hypot(*np.mgrid[-c:c:1 / S, -c:c:1 / S])[:n * S, :n * S]
trama = (np.abs(np.sin(an * 24 + (rr - 116) * .35)) < .28) & (np.abs(rr - 116) < 6.5); t.por(cor('3a1f0b'), borrar(trama.astype(float), 1.2) * .75)
for q in (122.5, 109.5): t.por(cor('2a1507'), (np.abs(rr - q) < .9) * .8)
t.por((0, 0, 0), np.where(i, np.clip((rr - 92) / 13, 0, 1) * .6, 0))
for k in range(4):
    a = k * np.pi / 2; x, y = c + np.cos(a) * 117, c + np.sin(a) * 117
    t.relevo(t.mascara(ret(x - 15, y - 15, x + 15, y + 15, 5)), 6); t.relevo(t.mascara(discos([(x, y, 7)])), 6, RUBI if k == 3 else MADEIRA, 1)
for k in range(4):
    a = k * np.pi / 2 + np.pi / 4; t.relevo(t.mascara(discos([(c + np.cos(a) * 117, c + np.sin(a) * 117, 6)])), 5)
t.salvar('mapa_aro')

# divisória e placa de criatura
t = Tela(420, 26); m = t.mascara(lambda d: d.polygon([(x * S, y * S) for x, y in [(6, 13), (190, 11), (230, 11), (414, 13), (230, 15), (190, 15)]], fill=255)); t.relevo(m, 2, contorno=1)
t.relevo(t.mascara(losangos([(210, 13, 10, 1.3), (180, 13, 5, 1.2), (240, 13, 5, 1.2)])), 5); t.relevo(t.mascara(losangos([(210, 13, 4.5, 1.3)])), 4, RUBI, .6); t.salvar('divisoria')
t = Tela(44, 44); t.sombra(t.mascara(losangos([(22, 22, 19, 1)])), 2); t.relevo(t.mascara(losangos([(22, 22, 19, 1)])), 4)
t.couro(t.mascara(losangos([(22, 22, 14, 1)])), '3a0d13', '8a262c', 6, 1); t.salvar('losango')
t = Tela(40, 40); t.relevo(t.mascara(losangos([(20, 20, 16, .75)])) & ~t.mascara(losangos([(20, 20, 10, .75)])), 3); t.salvar('mira')


# ícones
def icone(nome, camadas, n=64):
    t = Tela(n, n); t.sombra(np.any([t.mascara(c[0]) for c in camadas], 0), 2, .55, 1)
    for d, larg, r in camadas: t.relevo(t.mascara(d), larg, r, 1.4)
    t.salvar('icone_' + nome)


def poli(ps): return lambda d: d.polygon([(x * S, y * S) for x, y in ps], fill=255)


def coracao(d):
    q = np.linspace(0, 2 * np.pi, 120); d.polygon([((32 + 1.55 * 16 * np.sin(a) ** 3) * S, (30 - 1.5 * (13 * np.cos(a) - 5 * np.cos(2 * a) - 2 * np.cos(3 * a) - np.cos(4 * a))) * S) for a in q], fill=255)


def gota(d):
    q = np.linspace(0, 2 * np.pi, 120); d.polygon([((32 + 17 * np.sin(a) * np.sin(a / 2) ** 1.6) * S, (33 - 25 * np.cos(a)) * S) for a in q], fill=255)


def frasco(cor_liquido):
    return [(ret(25, 8, 39, 24, 2), 4, ACO), (discos([(32, 40, 18)]), 6, ACO), (lambda d: d.chord([17 * S, 25 * S, 47 * S, 55 * S], -8, 188, fill=255), 9, cor_liquido), (ret(24, 5, 40, 12, 2), 4, MADEIRA)]


icone('vida', [(coracao, 11, RUBI)])
icone('mana', [(gota, 10, SAFIRA)])
icone('folego', [(poli([(37, 5), (15, 36), (29, 36), (24, 59), (49, 26), (34, 26), (43, 5)]), 6, AMBAR)])
icone('pocao', frasco(RUBI))
icone('espada', [(poli([(52, 6), (57, 7), (58, 12), (28, 43), (21, 36)]), 5, ACO), (poli([(14, 33), (18, 29), (35, 46), (31, 50)]), 3, OURO), (poli([(19, 40), (24, 45), (12, 57), (7, 52)]), 4, MADEIRA)])
icone('alma', [(poli([(32, 4), (42, 18), (39, 25), (49, 24), (52, 40), (45, 54), (32, 60), (19, 54), (12, 40), (17, 25), (22, 30), (24, 16)]), 9, SAFIRA), (poli([(32, 28), (39, 42), (32, 54), (25, 42)]), 6, ACO)])
icone('viscoso', [(lambda d: [d.line([(32 * S, 32 * S), ((32 + 27 * np.cos(a)) * S, (32 + 27 * np.sin(a)) * S)], fill=255, width=3 * S) for a in np.arange(8) * np.pi / 4] + [d.line([((32 + r * np.cos(a)) * S, (32 + r * np.sin(a)) * S) for a in np.arange(9) * np.pi / 4], fill=255, width=3 * S) for r in (10, 18, 26)], 2, OSSO)])
icone('investida', [(poli([(6, 20), (34, 20), (34, 8), (59, 32), (34, 56), (34, 44), (6, 44), (18, 32)]), 8, ROXO)])
icone('orbes', [(discos([(32, 16, 11)]), 9, SAFIRA), (discos([(16, 44, 11)]), 9, SAFIRA), (discos([(48, 44, 11)]), 9, SAFIRA)])
icone('terremoto', [(poli([(4, 50), (18, 24), (27, 36), (36, 10), (47, 34), (52, 26), (60, 50)]), 7, AMBAR), (ret(4, 50, 60, 57, 2), 3, MADEIRA)])
icone('missao', [(poli([(12, 8), (46, 6), (52, 12), (50, 54), (18, 58), (12, 52)]), 4, OSSO), (poli([(22, 20), (42, 19), (42, 23), (22, 24)]), 2, MADEIRA), (poli([(22, 31), (42, 30), (42, 34), (22, 35)]), 2, MADEIRA), (discos([(40, 47, 7)]), 5, RUBI)])
for nome, r in (('forca', None), ('vitalidade', None), ('agilidade', None), ('espirito', None)): pass
