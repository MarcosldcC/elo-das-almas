class_name Falas
## Todo o texto falado do jogo: [quem, fala]. É daqui que sai a lista para gravar as vozes.
## Mudou uma frase já gravada? O arquivo de voz dela deixa de valer (o nome vem do texto).

const ABERTURA := [
	["Kaion", "Acabou. O Rei Oco caiu. Dez anos de guerra, e a coroa é nossa."], ["Aldric", "Nossa? Você era o mais forte de Umbraval, irmão."], ["Aldric", "Mas uma coroa só cabe em uma cabeça."],
]
const TRAICAO := [["Aldric", "Aqui, quem morre não volta. É a lei."], ["O Elo", "Lei negada."]]
const DESPERTAR := [
	["Kaion", "Eu... estou vivo? Cadê minha espada? Cadê minha força?"], ["O Elo", "Nível zero. Sem armadura. Sem coroa. Mas quem morre por traição ganha um elo com as almas."],
	["O Elo", "Sobreviva. Prenda almas. Cobre a dívida."],
]
const MORTE := [["O Elo", "Ainda não. Levante."]]
const TOME_INICIO := [
	["Tomé", "Eu conheço esse rosto. Enterraram você ontem, rapaz."], ["Tomé", "Aldric tomou a coroa e fechou o Trono com uma barreira. Só a Lâmina do Crepúsculo a corta, e ela foi partida em três."],
	["Tomé", "Essas adagas não cortam nem pão. Escolha uma arma minha. As outras, você encontra pelo caminho."],
]
const TOME_CERVO := [
	["Tomé", "Umbraval é grande demais para as suas pernas. Leve meu cervo: ele vem quando você assobia, e sabe nadar."], ["Tomé", "Comece pela mata, seguindo a estrada. Os lobos avisam antes do bote: espere, esquive e bata."],
]
const TOME_AJUDA := [["Tomé", "Siga a coluna de luz. Se perder a estrada, chame a trilha de almas."], ["Tomé", "Esquive bem na hora do golpe e o tempo fica mais lento."]]
const TOME_SELOS := [
	["Tomé", "Aldric não agiu sozinho. Quem ergueu a barreira foi a Rainha sem Nome, e ela dorme no fundo do abismo, embaixo do Trono."],
	["Tomé", "Sete guardiões guardam sete selos, cada um em um reino. O círculo de pedras a oeste daqui acordou: é por lá que se vai."], ["Tomé", "Comece pela Geada Eterna. E leve casaco."],
]
const TOME_RAINHA := [["Tomé", "Sete selos... Eu contei essa história a vida toda e nunca achei que veria o fim dela."], ["Tomé", "Desça. E volte, rapaz. Alguém precisa me contar como acaba."]]
const TOME_FIM := [["Tomé", "A mesa da estalagem tem um lugar com o seu nome. Eu mesmo entalhei."]]
const BRASA_ESPERA := [["Brasa", "Me traga os três fragmentos: um no lago, um no cemitério, um na caldeira. Enquanto isso, eu cuido do que você tem."]]
const BRASA_FORJA := [["Brasa", "Água, osso e fogo. Os três pedaços! Segura firme que isso vai doer no ouvido."]]
const BRASA_DEPOIS := [["Brasa", "Essa lâmina não enferruja nem perdoa. Mas tudo pode ficar melhor na minha bigorna."]]
const RUNA := [["Runa", "Fique parado um instante. Pronto: feridas fechadas e frascos cheios."], ["Runa", "As almas que caem voltam sozinhas. Você, não abuse."]]
const LIA := [["Lia", "Se está de pé e tem ouro, é meu cliente favorito."]]
const MARTA := [["Marta", "Cama limpa, lençol quase sem furo. Deite em qualquer uma: aqui ninguém cobra de quem morreu por nós."]]
const ALDRIC_FIM := [["Aldric", "Você devia... estar morto."], ["Kaion", "Eu estava."], ["Aldric", "Não fui eu quem planejou. Me poupe e eu digo quem ergueu a barreira."]]
const ALDRIC_POUPADO := [["Aldric", "Foi a Rainha sem Nome. Ela vive embaixo do Trono, e já sabe que você voltou."], ["Kaion", "Então ela sabe o que vem agora."]]
const ALDRIC_PRESO := [["O Elo", "Alma presa: Aldric, o Coroado. O traidor agora luta por você."], ["Kaion", "Irmão... levante. Temos trabalho."]]
const ABISMO_FECHADO := [["O Elo", "O último andar tem sete fechaduras. Ela só abre para quem traz os sete selos."]]
const RAINHA_ENCONTRO := [
	["Rainha sem Nome", "Tantos degraus para chegar aonde você já esteve. Fui eu que segurei a sua mão quando você morreu."], ["Kaion", "Você é o Elo."],
	["Rainha sem Nome", "Eu sou o que sobra quando apagam um nome. Dei a você cada alma. Agora quero todas de volta."],
]
const RAINHA_QUEDA := [
	["Rainha sem Nome", "Então termine. Mas saiba: sem mim, o elo se desfaz e os mortos ficam mortos. Inclusive você."], ["Kaion", "Qual era o seu nome?"],
	["Rainha sem Nome", "Ninguém nunca perguntou."],
]
const FIM_NOME := [["Rainha sem Nome", "Ísis. Meu nome era Ísis."], ["O Elo", "Um nome dito é um nome vivo. O elo não precisa mais de dona."], ["Kaion", "Então ele é de quem quiser ficar. Vamos para casa."]]
const FIM_COROA := [["Kaion", "Chega de rainhas."], ["O Elo", "A coroa cai. O elo agora obedece a você, e pesa mais do que parecia."], ["Kaion", "Pesa. Mas eu carrego."]]
## Saudações de quem anda pelas vilas.
const PASSANTES := [
	["Morador", "Meu avô dizia que o mapa tinha borda. Depois ele saiu e nunca achou."], ["Moradora", "Ouvi o sino da cripta de novo. E a cripta não tem sino."],
	["Vigia", "De noite eles enxergam menos. Você também."], ["Morador", "Baú sem dono é presente. Baú com guarda é trabalho."],
	["Moradora", "Se a estrada sumir na neblina, siga as pedras em pé. Alguém as pôs ali por isso."], ["Vigia", "Golem não nada. Lembre disso quando estiver correndo."],
]
const SELO := [["O Elo", "Um selo a menos entre você e ela."]]


## Falas do guia de um reino, com o nome de quem fala.
static func do_guia(reino: int, etapa: int) -> Array:
	var f: Dictionary = Reinos.FICHAS[reino]
	var quem: String = f.guia[0]
	match etapa:
		0: return [[quem, f.falas[0]], [quem, f.falas[1]]]
		1, 2: return [[quem, f.falas[2]]]
	return [[quem, DESPEDIDAS[reino]]]


const DESPEDIDAS := {
	1: "A matilha se calou. Hoje a vila dorme de janela aberta.", 2: "Sinta: o vento parou de repetir o nome dele.", 3: "A água voltou a se mexer. Isso é bom. Isso é muito bom.",
	4: "Ouve? Silêncio. A cratera nunca fez silêncio.", 5: "O canto parou. Eu quase senti falta.", 6: "O círculo girou. Vou poder morrer sabendo para que lado.",
	7: "Os sinos tocaram sozinhos quando ela caiu. Foi lindo. Foi horrível.",
}


static func codigo(quem: String, texto: String) -> String:
	var nome := quem.to_lower().replace(" ", "_")
	for troca: String in ["áa", "ãa", "ée", "êe", "íi", "óo", "ôo", "úu", "çc"]:
		nome = nome.replace(troca[0], troca[1])
	return "%s_%s" % [nome, (quem + texto).md5_text().left(8)]


## Tudo que precisa de voz gravada, na ordem da história.
static func todas() -> Array:
	var lista: Array = ABERTURA + TRAICAO + DESPERTAR + MORTE + TOME_INICIO + TOME_CERVO + TOME_AJUDA + BRASA_ESPERA + BRASA_FORJA + BRASA_DEPOIS + RUNA + LIA + MARTA
	lista += ALDRIC_FIM + ALDRIC_POUPADO + ALDRIC_PRESO + TOME_SELOS
	for reino: int in Reinos.FICHAS:
		for etapa: int in [0, 1, 3]:
			lista += do_guia(reino, etapa)
	lista += SELO + ABISMO_FECHADO + TOME_RAINHA + RAINHA_ENCONTRO + RAINHA_QUEDA + FIM_NOME + FIM_COROA + TOME_FIM + PASSANTES
	return lista
