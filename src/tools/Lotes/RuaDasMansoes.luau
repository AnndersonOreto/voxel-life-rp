--!strict
-- Os terrenos da Rua das Mansões (VOX-30), da entrada do bairro até o fim da rua. Cada um é
-- um trecho da rua, de `s0` a `s1` (studs desde a Avenida Central), do lado de fora da curva
-- (`lado` 1) ou do de dentro (-1), com `fundo` studs. Vizinhos dividem a mesma divisa: os
-- muros ficam colados. Onde sobra um vão entre dois terrenos há natureza ou passagem.

export type Terreno = {
	id: string,
	nome: string,
	s0: number?,
	s1: number?,
	lado: number?,
	fundo: number,
	frente: number?,
	balao: boolean?, -- a frente acompanha a calçada do balão de retorno
	esquina: boolean?, -- por dentro da curva: os fundos afinam, e o lote é só a parte larga
	canto: { number }?, -- depois do balão: distância do eixo da rua e largura
	nota: string,
}

local function t(n: number, s0: number, s1: number, lado: number, fundo: number, nota: string): Terreno
	return { id = "mansao-" .. n, nome = "Mansão " .. n, s0 = s0, s1 = s1, lado = lado, fundo = fundo, nota = nota }
end

local Rua = {}

Rua.VIA = "Rua das Mansões"
Rua.LONGE = 36 -- do fim da rua até a frente da maior mansão (o balão de retorno fica no meio)

Rua.TERRENOS = {
	-- lado de fora, subindo
	t(1, 500, 572, 1, 85, "casa de fazenda moderna, 2 andares"),
	t(2, 572, 640, 1, 86, "térrea em L, telhado de quatro águas"),
	t(3, 640, 700, 1, 86, "cubos brancos, garagem para 3"),
	t(4, 700, 752, 1, 92, "clássica com colunas, garagem nos fundos"),
	t(5, 752, 806, 1, 105, "torre de 3 andares com terraços"),
	t(6, 806, 852, 1, 110, "térrea no fundo do terreno, entrada comprida com palmeiras"),
	t(7, 872, 926, 1, 115, "mansão grande com pátio de carros e fonte"),
	t(8, 926, 972, 1, 105, "grafite e cedro, andar de cima em balanço"),
	t(9, 972, 1040, 1, 120, "celeiro moderno com quadra de tênis"),
	t(10, 1064, 1130, 1, 110, "3 andares em degraus, concreto e madeira"),
	t(11, 1130, 1190, 1, 100, "tijolo, 3 andares"),
	t(12, 1190, 1240, 1, 95, "recuada, piscina na frente"),
	-- lado de dentro, subindo
	t(13, 410, 470, -1, 72, "mediterrânea, telhado de quatro águas"),
	t(14, 470, 532, -1, 80, "térrea em volta da piscina"),
	t(15, 532, 590, -1, 80, "azul-acinzentada com varanda"),
	t(16, 590, 650, -1, 80, "vidro e madeira, 2 andares"),
	t(17, 985, 1050, -1, 65, "a menor da rua, um andar"),
	t(18, 1050, 1114, -1, 75, "2 andares com jardim mais baixo"),
	t(19, 1114, 1178, -1, 80, "3 andares com terraço no alto"),
	t(20, 1178, 1240, -1, 78, "pavilhão de vidro com vista"),
	{
		id = "mansao-21",
		nome = "Mansão do Alto",
		frente = 150,
		fundo = 130,
		nota = "a maior de todas, no fim da rua: 3 andares, garagem para 5, quadra e piscina",
	},
} :: { Terreno }

return Rua
