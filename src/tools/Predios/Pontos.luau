--!strict
-- Pontos de função dos prédios (etiqueta PontoDoPredio): dá um id único a cada um e confere
-- se cada prédio tem o que as mecânicas precisam. Um módulo usa esses pontos declarando
-- `building = "<tipo>"` no tipo de ponto do manifesto (veja src/server/Markers).
--
-- O id é <lote>-<tipo>-<n>: n é o número do próprio ponto (quarto 301, bomba 4), se todos os
-- pontos do tipo tiverem um; senão, é a ordem pela posição no prédio (de baixo para cima e
-- da frente para o fundo). Construir o mesmo prédio de novo dá os mesmos ids.

local Kit = require(script.Parent.Kit)

local Pontos = {}

-- Atributos que já numeram o ponto.
local NUMEROS = { "quarto", "numero" }

-- O mínimo de cada prédio do centro (critérios do VOX-29): lote -> tipo -> quantos.
Pontos.EXIGIDOS = {
	academia = { recepcao = 1, mensalidade = 1, treino = 10 },
	agencia = { recepcao = 1, vagas = 22 },
	["artigos-de-pesca"] = { loja_de_pesca = 1, venda_de_peixe = 1 },
	pier = { ponto_de_pesca = 14, limpar_peixe = 2, atracadouro = 2, mirante = 1 },
	restaurante = {
		recepcao_do_restaurante = 1,
		mesa_do_restaurante = 12,
		caixa_do_restaurante = 1,
		cozinha_do_restaurante = 3,
		entrega_de_mercadoria = 1,
	},
	bar = { bar = 4, barman = 1, musica_ao_vivo = 1 },
	club = {
		bilheteria_da_balada = 1,
		seguranca_da_balada = 1,
		pista_de_danca = 4,
		cabine_de_dj = 1,
		bar = 3,
		camarote = 1,
		escritorio_do_promoter = 1,
	},
	palco = { palco = 3, camarim = 2, mesa_de_som = 1, bilheteria_do_palco = 2 },
	["praia-estacionamento"] = { vaga = 24 },
	praia = { salva_vidas = 3, ducha = 3, fogueira = 1, quiosque = 2 },
	deposito = {
		balcao_do_transportador = 2,
		retirada_de_mercadoria = 1,
		coleta_a_pe = 3,
		coleta_de_caminhao = 5,
		vaga_de_caminhao = 4,
	},
	["carro-forte"] = {
		balcao_do_carro_forte = 1,
		coleta_do_carro_forte = 1,
		cofre_do_carro_forte = 1,
		vaga_de_carro_forte = 3,
	},
	["base-de-combustivel"] = {
		balcao_da_base = 1,
		carregamento_de_combustivel = 2,
		vaga_de_caminhao_tanque = 2,
	},
	fazendas = { canteiro = 30, venda_de_sementes = 1, venda_de_colheita = 1 },
	porto = {
		recepcao = 1,
		emprego_no_porto = 1,
		alfandega = 1,
		despachante = 2,
		uniforme_de_estivador = 1,
		controle_do_porto = 1,
		diretoria_do_porto = 1,
		conferente = 1,
		carga_do_armazem = 2,
		carga_solta = 1,
		bloco_de_conteineres = 4,
		guindaste = 2,
		atracacao = 2,
		atracadouro = 2,
		portaria_do_porto = 1,
		balanca_de_caminhao = 1,
		raio_x_de_carga = 1,
		vaga_de_caminhao = 4,
		mirante = 1,
	},
	marina = { vaga_de_manutencao = 1, bancada = 1, balcao_da_marina = 1, venda_de_barco = 1, atracadouro = 2 },
	banco = { caixa = 5, atm = 2, cofre = 1, gerencia = 1 },
	concessionaria = {
		exposicao_de_carro = 6,
		venda_de_carro = 2,
		contrato_de_carro = 3,
		gerencia_da_concessionaria = 1,
		entrega_de_carro = 1,
	},
	delegacia = {
		recepcao = 1,
		cela_comum = 12,
		cela_federal = 7,
		arsenal = 1,
		uniforme_policial = 1,
		viatura = 1,
		vaga_de_viatura = 1,
		heliponto = 1,
	},
	imobiliaria = {
		maquete_da_cidade = 1,
		maquete_de_casa = 8,
		mapa_de_terrenos = 1,
		atendimento_da_imobiliaria = 3,
		contrato_de_imovel = 1,
	},
	["loja-de-moveis"] = {
		exposicao_de_moveis = 25,
		atendimento_da_loja = 1,
		caixa_da_loja_de_moveis = 4,
		retirada_de_moveis = 2,
		estoque_da_loja_de_moveis = 1,
		entrega_de_mercadoria = 1,
		gerencia_da_loja_de_moveis = 1,
		vaga = 6,
	},
	favela = { venda_de_contrabando = 2, venda_de_armas = 2, mirante = 2, torre_de_radio = 1 },
	["base-da-faccao"] = {
		bancada_de_armas = 2,
		deposito_da_faccao = 1,
		painel_da_faccao = 1,
		cofre_da_faccao = 1,
		vigia_da_faccao = 1,
	},
	["estacao-leste"] = { bilheteria = 2, embarque = 5 },
	["estacao-industrial"] = { bilheteria = 2, embarque = 8 },
	["estacao-montanha"] = { bilheteria = 1, embarque = 5 },
	["estacao-oeste"] = { bilheteria = 2, embarque = 5, mirante = 1 },
	pista = { spawn_de_aviao = 3 },
	terminal = {
		check_in = 6,
		raio_x = 2,
		portao_de_embarque = 2,
		embarque_de_passageiros = 2,
		esteira_de_malas = 1,
		informacoes_do_aeroporto = 1,
		ponto_de_taxi = 2,
	},
	["torre-de-controle"] = { torre_de_controle = 3 },
	hangar = {
		balcao_dos_pilotos = 1,
		vestiario_dos_pilotos = 1,
		manutencao_de_aviao = 1,
		vaga_do_hangar = 1,
	},
	heliponto = { spawn_de_helicoptero = 1, embarque_de_helicoptero = 1, vaga = 2 },
	["aeroporto-estacionamento"] = { vaga = 11 },
	faculdade = { matricula = 1, mensalidade = 1, aula = 4, professor = 4, prova = 1, diploma = 1 },
	hospital = { recepcao = 1, maca = 5, leito = 12, farmacia = 1, uniforme_medico = 1, ambulancia = 1 },
	hotel = {
		recepcao_do_hotel = 1,
		porta_do_quarto = 20,
		cama_do_quarto = 20,
		bau_do_quarto = 20,
		vaga_do_hotel = 20,
		giro_diario = 1,
	},
	igreja = { altar = 1, sino = 1, vaga = 5 },
	jornal = { recepcao = 1, redacao = 1, banca = 1, grafica = 1 },
	["loja-de-armas"] = { loja_de_armas = 1, municao = 1, porte = 1, prova_de_porte = 1 },
	minas = { minerio_1 = 24, minerio_2 = 20, minerio_3 = 20 },
	mineradora = { venda_minerio = 2, forno = 6, entrega_de_mercadoria = 2, vaga = 3 },
	madeireira = { venda_tora = 2, serra = 2, entrega_de_mercadoria = 2 },
	floresta = { arvore = 60 },
	["base-jump"] = { salto = 1, pouso = 1 },
	mercado = { caixa_do_mercado = 1, mochilas = 1, kits_medicos = 1, entrega_de_mercadoria = 1 },
	oficina = {
		elevador = 4,
		pintura = 1,
		tunagem = 1,
		pneus = 1,
		guincho = 1,
		balcao_da_oficina = 1,
		ponto_do_mecanico = 1,
		estoque_de_pecas = 1,
		bancada = 1,
		vaga = 2,
	},
	["posto-1"] = { bomba = 8, conveniencia = 1, lava_rapido = 1, calibrador = 1, atm = 1 },
	["posto-2"] = {
		bomba = 12,
		lanchonete = 1,
		cozinha = 1,
		conveniencia = 1,
		chuveiro = 1,
		calibrador = 1,
		entrega_de_mercadoria = 1,
		vaga = 3,
		vaga_de_caminhao = 2,
	},
	["posto-3"] = { bomba = 4, conveniencia = 1, cafe = 1, estoque = 1, calibrador = 1, vaga = 2 },
	["caixa-da-praia"] = { atm = 2 },
	["caixa-do-residencial"] = { atm = 2 },
	["caixa-industrial"] = { atm = 2 },
	praca = { vaga = 1, retirada_de_veiculo = 1 },
	prefeitura = { atendimento = 1, urna = 1, tesouro = 1, plenario_camara = 1, plenario_senado = 1, heliponto = 1 },
} :: { [string]: { [string]: number } }

for i = 1, 21 do -- Rua das Mansões
	Pontos.EXIGIDOS["mansao-" .. i] = { casa = 1, garagem = 2, cozinha = 1 }
end
for i = 1, 5 do -- Casas da Encosta
	Pontos.EXIGIDOS["casa-encosta-" .. i] = { casa = 1, garagem = 2, cozinha = 1 }
end
for i = 1, 23 do -- Residencial
	local media = i <= 3 or i == 6 or i == 11 or i == 13
	Pontos.EXIGIDOS["casa-" .. i] = { casa = 1, garagem = if media then 2 else 1, cozinha = 1 }
end

for i = 1, 15 do -- terrenos à venda da Rua do Retorno
	Pontos.EXIGIDOS["terreno-" .. i] = { terreno = 1, area_de_construcao = 1 }
end

for i = 1, 9 do -- empresas à venda
	local e: { [string]: number } = { empresa = 1, balcao = 1, estoque = 2, entrega_de_mercadoria = 1, escritorio = 1 }
	if i ~= 3 and i ~= 4 then
		e.vaga = 2 -- as do centro usam o estacionamento ao lado
	end
	Pontos.EXIGIDOS["empresa-" .. i] = e
end

-- Os pontos de um modelo, por tipo.
function Pontos.doModelo(modelo: Instance): { [string]: { BasePart } }
	local tipos: { [string]: { BasePart } } = {}
	for _, p in modelo:GetDescendants() do
		local tipo = p:GetAttribute("tipo")
		if p:IsA("BasePart") and type(tipo) == "string" and p:HasTag(Kit.TAG_PONTO) then
			tipos[tipo] = tipos[tipo] or {}
			table.insert(tipos[tipo], p)
		end
	end
	return tipos
end

-- O número que o grupo já traz (todos têm e nenhum repete), ou nil.
local function numerados(grupo: { BasePart }): string?
	for _, nome in NUMEROS do
		local vistos: { [any]: boolean } = {}
		local serve = true
		for _, p in grupo do
			local v = p:GetAttribute(nome)
			if type(v) ~= "number" or vistos[v] then
				serve = false
				break
			end
			vistos[v] = true
		end
		if serve then
			return nome
		end
	end
	return nil
end

-- Dá os ids de um prédio. `cf`: o meio do lote (a ordem não depende do giro do prédio).
function Pontos.identificar(modelo: Instance, id: string, cf: CFrame): number
	local n = 0
	for tipo, grupo in Pontos.doModelo(modelo) do
		local nome = numerados(grupo)
		local ordem: { { any } } = {}
		for _, p in grupo do
			local r = cf:PointToObjectSpace(p.Position)
			table.insert(ordem, { p, math.round(r.Y), math.round(r.Z), math.round(r.X) })
		end
		table.sort(ordem, function(a: { any }, b: { any }): boolean
			for k = 2, 4 do
				if a[k] ~= b[k] then
					return a[k] < b[k]
				end
			end
			return false
		end)
		for i, item in ordem do
			local p = item[1] :: BasePart
			local numero = if nome then p:GetAttribute(nome) else i
			p:SetAttribute("id", `{id}-{tipo}-{numero}`)
			n += 1
		end
	end
	return n
end

-- Confere um prédio: ids únicos, nomes de tipo que o manifesto aceita e os pontos exigidos.
function Pontos.conferir(modelo: Instance, id: string, vistos: { [string]: boolean }?): { string }
	local problemas = {}
	local ja: { [string]: boolean } = vistos or {}
	local tipos = Pontos.doModelo(modelo)
	for tipo, grupo in tipos do
		if #tipo > 32 or not string.match(tipo, "^[a-z][a-z0-9_]*$") then
			table.insert(problemas, `{id}: tipo de ponto com nome inválido: {tipo}`)
		end
		for _, p in grupo do
			local pid = p:GetAttribute("id")
			if type(pid) ~= "string" then
				table.insert(problemas, `{id}: um ponto {tipo} está sem id`)
			elseif ja[pid] then
				table.insert(problemas, `{id}: id repetido: {pid}`)
			else
				ja[pid] = true
			end
		end
	end
	for tipo, minimo in Pontos.EXIGIDOS[id] or {} do
		local tem = if tipos[tipo] then #tipos[tipo] else 0
		if tem < minimo then
			table.insert(problemas, `{id}: precisa de {minimo} ponto(s) {tipo}, tem {tem}`)
		end
	end
	table.sort(problemas)
	return problemas
end

return Pontos
