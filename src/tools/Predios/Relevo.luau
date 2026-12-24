--!strict
-- Letras em relevo para letreiros de fachada (VOX-31): blocos de verdade, num desenho de voxels.
-- Dão para ler de longe e de lado, e não somem atrás de vidro como o texto do Roblox.

local Kit = require(script.Parent.Kit)

local Relevo = {}

-- Cada letra em 5 linhas, de cima para baixo.
Relevo.LETRAS = {
	A = { ".##.", "#..#", "####", "#..#", "#..#" },
	C = { "####", "#...", "#...", "#...", "####" },
	D = { "###.", "#..#", "#..#", "#..#", "###." },
	E = { "####", "#...", "###.", "#...", "####" },
	G = { "####", "#...", "#.##", "#..#", "####" },
	H = { "#..#", "#..#", "####", "#..#", "#..#" },
	L = { "#...", "#...", "#...", "#...", "####" },
	N = { "#...#", "##..#", "#.#.#", "#..##", "#...#" },
	O = { "####", "#..#", "#..#", "#..#", "####" },
	R = { "####", "#..#", "####", "#.#.", "#..#" },
	V = { "#...#", "#...#", "#...#", ".#.#.", "..#.." },
	[" "] = { "..", "..", "..", "..", ".." },
} :: { [string]: { string } }

function Relevo.largura(texto: string, altura: number): number
	local n = 0
	for i = 1, #texto do
		n += #Relevo.LETRAS[string.sub(texto, i, i)][1] + 1
	end
	return (n - 1) * altura / 5
end

-- Escreve com o meio em x e a base em y; as letras saem de z para a rua (-Z).
function Relevo.escrever(
	o: Kit.Obra,
	texto: string,
	x: number,
	y: number,
	z: number,
	altura: number,
	relevo: number,
	cor: Color3,
	material: Enum.Material?
)
	local q = altura / 5
	-- quem lê está em -Z: a esquerda dele é +x
	local a = x + Relevo.largura(texto, altura) / 2
	for i = 1, #texto do
		local linhas = Relevo.LETRAS[string.sub(texto, i, i)]
		local n = #linhas[1]
		local feito: { [number]: boolean } = {}
		for l = 1, 5 do
			local c = 1
			while c <= n do
				if string.sub(linhas[l], c, c) ~= "#" or feito[l * 10 + c] then
					c += 1
					continue
				end
				local function cheio(li: number, de: number, ate: number): boolean
					return li <= 5 and string.sub(linhas[li], de, ate) == string.rep("#", ate - de + 1)
				end
				local d = c
				while d < n and cheio(l, d + 1, d + 1) and not feito[l * 10 + d + 1] do
					d += 1
				end
				local b = l
				while cheio(b + 1, c, d) do
					b += 1
				end
				for li = l, b do
					for co = c, d do
						feito[li * 10 + co] = true
					end
				end
				o:enfeite(
					"Letra",
					a - d * q,
					a - (c - 1) * q,
					y + (5 - b) * q,
					y + (6 - l) * q,
					z - relevo,
					z,
					cor,
					material
				)
				c = d + 1
			end
		end
		a -= (n + 1) * q
	end
end

return Relevo
