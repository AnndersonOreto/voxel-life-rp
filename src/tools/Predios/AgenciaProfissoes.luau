--!strict
-- Catálogo das profissões expostas na Agência de Empregos (VOX-29). Levels, salários e
-- categorias vêm do mapa mental do dono. No jogo, o módulo Jobs (VOX-47)
-- reescreve os painéis pelo atributo `profissao`, no idioma do jogador e com os valores do Config
-- dele. Esta lista é o texto que aparece no Studio.
--
-- Para mudar uma profissão de seção, troque o `grupo`: os expositores se arrumam sozinhos,
-- em ordem de level dentro da seção.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local World = Style.World

export type Profissao = {
	id: string,
	nome: string,
	grupo: string, -- honestas, governamentais, criminosas ou vip
	level: number,
	salario: string,
	extra: string?, -- como ganha além do salário (ou no lugar dele)
	estudo: boolean?,
	vip: boolean?,
	descricao: string,
}
-- `luz`: cor dos filetes e das telas acesas (sem ela, a cor da seção)
export type Grupo = { nome: string, cor: Color3, letra: Color3, luz: Color3? }

local Profissoes = {}

Profissoes.GRUPOS = {
	honestas = {
		nome = "HONESTAS",
		cor = World.cinza:Lerp(World.cinzaClaro, 0.3),
		letra = World.branco,
		luz = World.branco,
	},
	governamentais = { nome = "GOVERNAMENTAIS", cor = World.azul, letra = World.branco },
	criminosas = { nome = "CRIMINOSAS", cor = World.vermelho, letra = World.branco },
	vip = { nome = "VIP", cor = World.amarelo:Lerp(World.latao, 0.35), letra = World.preto },
} :: { [string]: Grupo }

Profissoes.ORDEM = { "honestas", "governamentais", "criminosas", "vip" }

local LISTA: { Profissao } = {
	{
		id = "desempregado",
		nome = "Desempregado",
		grupo = "honestas",
		level = 0,
		salario = "$ 0",
		descricao = "Sem função e sem patrão. É como todo mundo chega à cidade.",
	},
	{
		id = "pescador",
		nome = "Pescador",
		grupo = "honestas",
		level = 0,
		salario = "$ 100",
		extra = "mais a venda dos peixes",
		descricao = "Pesca no píer, dos peixes comuns aos lendários, e vende o que pegar.",
	},
	{
		id = "lenhador",
		nome = "Lenhador",
		grupo = "honestas",
		level = 0,
		salario = "$ 150",
		extra = "mais a venda da madeira",
		descricao = "Derruba árvores e vende as toras, ou faz tábuas para ganhar mais.",
	},
	{
		id = "fazendeiro",
		nome = "Fazendeiro",
		grupo = "honestas",
		level = 1,
		salario = "$ 200",
		extra = "mais a venda da colheita",
		descricao = "Planta, espera crescer e vende suas frutas e legumes.",
	},
	{
		id = "transportador",
		nome = "Transportador",
		grupo = "honestas",
		level = 1,
		salario = "$ 250",
		extra = "mais cada entrega",
		descricao = "Entrega cargas a pé, de caminhão, de combustível e no carro-forte.",
	},
	{
		id = "taxista",
		nome = "Taxista",
		grupo = "honestas",
		level = 2,
		salario = "$ 350",
		extra = "mais cada corrida",
		descricao = "Leva passageiros pela cidade e cobra pela distância.",
	},
	{
		id = "mecanico",
		nome = "Mecânico",
		grupo = "honestas",
		level = 3,
		salario = "$ 400",
		extra = "mais cada serviço",
		descricao = "Conserta, reboca, pinta e melhora os veículos dos jogadores.",
	},
	{
		id = "minerador",
		nome = "Minerador",
		grupo = "honestas",
		level = 4,
		salario = "$ 450",
		extra = "mais a venda dos minérios",
		descricao = "Desce às minas, tira ferro e ouro e derrete em barras.",
	},
	{
		id = "maquinista",
		nome = "Maquinista",
		grupo = "honestas",
		level = 5,
		salario = "$ 600",
		extra = "mais cada percurso",
		descricao = "Conduz o trem entre as estações e ganha a cada percurso concluído.",
	},
	{
		id = "promoter",
		nome = "Promoter",
		grupo = "honestas",
		level = 6,
		salario = "$ 700",
		descricao = "Anima a boate como barman, pirotécnico, DJ ou astro.",
	},
	{
		id = "medico",
		nome = "Médico",
		grupo = "honestas",
		level = 10,
		salario = "$ 1.200",
		descricao = "Socorre feridos e trata pacientes no Hospital, de enfermeiro a doutor.",
	},
	{
		id = "jornalista",
		nome = "Jornalista",
		grupo = "honestas",
		level = 12,
		salario = "$ 1.000",
		descricao = "Escreve as matérias do jornal vendido nas bancas da cidade.",
	},
	{
		id = "advogado",
		nome = "Advogado",
		grupo = "honestas",
		level = 17,
		salario = "$ 2.100",
		extra = "mais os honorários",
		estudo = true,
		descricao = "Atende nas celas e tira clientes da prisão antes do fim da pena.",
	},
	{
		id = "professor",
		nome = "Professor",
		grupo = "honestas",
		level = 25,
		salario = "$ 0",
		extra = "ganha por aula dada",
		estudo = true,
		descricao = "Assume as aulas e as provas da Faculdade, que acontecem de hora em hora.",
	},
	{
		id = "aposentado",
		nome = "Aposentado",
		grupo = "honestas",
		level = 100,
		salario = "$ 10.000",
		descricao = "Já trabalhou o bastante: não faz nada e recebe o maior salário.",
	},
	{
		id = "policial",
		nome = "Policial",
		grupo = "governamentais",
		level = 8,
		salario = "$ 850 a 8.200",
		extra = "conforme a patente",
		descricao = "Patrulha a cidade, prende procurados e sobe de Recruta a Comandante.",
	},
	{
		id = "politico",
		nome = "Político",
		grupo = "governamentais",
		level = 35,
		salario = "$ 2.250 a 10.000",
		extra = "conforme o cargo eleito",
		estudo = true,
		descricao = "Disputa eleições para Deputado, Senador ou Presidente e muda as leis.",
	},
	{
		id = "contrabandista",
		nome = "Contrabandista",
		grupo = "criminosas",
		level = 9,
		salario = "$ 0",
		extra = "ganha com as vendas",
		descricao = "Fabrica, embala e vende mercadoria ilegal em pontos da cidade e da favela.",
	},
	{
		id = "assaltante",
		nome = "Assaltante",
		grupo = "criminosas",
		level = 13,
		salario = "$ 0",
		extra = "ganha com os roubos",
		descricao = "Rouba pessoas, caixas eletrônicos, lojas, carros-fortes e bancos.",
	},
	{
		id = "assassino",
		nome = "Assassino",
		grupo = "criminosas",
		level = 21,
		salario = "$ 0",
		extra = "$ 1.000 por contrato",
		descricao = "Cumpre os contratos da lista, feitos por outros jogadores.",
	},
	{
		id = "piloto",
		nome = "Piloto",
		grupo = "vip",
		level = 3,
		salario = "$ 1.750",
		extra = "mais cada voo",
		vip = true,
		descricao = "Pilota aviões e cobra por viagens de lazer ou de transporte.",
	},
}
Profissoes.LISTA = LISTA

-- As profissões de uma seção, em ordem de level (no empate, a ordem da lista).
function Profissoes.doGrupo(grupo: string): { Profissao }
	local saida: { Profissao } = {}
	local ordem: { [Profissao]: number } = {}
	for i, p in LISTA do
		if p.grupo == grupo then
			table.insert(saida, p)
			ordem[p] = i
		end
	end
	table.sort(saida, function(a, b)
		if a.level ~= b.level then
			return a.level < b.level
		end
		return ordem[a] < ordem[b]
	end)
	return saida
end

return Profissoes
