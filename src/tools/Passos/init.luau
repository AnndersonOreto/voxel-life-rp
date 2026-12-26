--!strict
-- Som de passos (VOX-124): acha os pisos sem tipo.
--
--   local Passos = require(game.ServerStorage.Ferramentas.Passos)
--   print(Passos.verificar())  -- pisos lisos que usam o som neutro, com um exemplo de cada
--
-- Para mudar um piso à mão: atributo "Passo" (texto) na peça ou no modelo, com um dos tipos de
-- ReplicatedStorage.Modules.Steps.Floors.KINDS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Modules.Steps.Floors)

local Passos = {}

local DE, ATE = Vector3.new(-1500, 260, -1500), Vector3.new(1500, -10, 1300)
local VAO = 4.7 -- studs livres em cima para caber uma pessoa
local ANDARES = 14

-- Varre o mapa de cima a baixo, andar por andar, e conta os pisos que ninguém disse quais são.
function Passos.verificar(passo: number?): string
	local lado = passo or 7
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local achados: { [string]: { vezes: number, onde: string } } = {}
	local total, inicio = 0, os.clock()
	for x = DE.X, ATE.X, lado do
		for z = DE.Z, ATE.Z, lado do
			local y = DE.Y
			for _ = 1, ANDARES do
				local hit = workspace:Raycast(Vector3.new(x, y, z), Vector3.yAxis * (ATE.Y - y), params)
				if hit == nil then
					break
				end
				local livre = workspace:Raycast(hit.Position + Vector3.yAxis * 0.3, Vector3.yAxis * VAO, params) == nil
				if hit.Normal.Y > 0.7 and livre then
					total += 1
					if Floors.find(hit.Instance, hit.Material) == nil then
						local chave = `{hit.Instance.Name} ({hit.Material.Name})`
						local achado = achados[chave] or { vezes = 0, onde = hit.Instance:GetFullName() }
						achado.vezes += 1
						achados[chave] = achado
					end
				end
				y = hit.Position.Y - 0.6
				if y < ATE.Y then
					break
				end
			end
			if os.clock() - inicio > 0.05 then
				task.wait()
				inicio = os.clock()
			end
		end
	end
	local linhas: { { vezes: number, texto: string } } = {}
	local semTipo = 0
	for chave, achado in achados do
		semTipo += achado.vezes
		table.insert(linhas, { vezes = achado.vezes, texto = `{achado.vezes}x {chave}: {achado.onde}` })
	end
	table.sort(linhas, function(a, b)
		return a.vezes > b.vezes
	end)
	local texto = { `{semTipo} de {total} pontos sem tipo ({#linhas} nomes)` }
	for _, linha in linhas do
		table.insert(texto, linha.texto)
	end
	return table.concat(texto, "\n")
end

return Passos
