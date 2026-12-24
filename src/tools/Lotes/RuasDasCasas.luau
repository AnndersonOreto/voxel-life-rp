--!strict
-- Os terrenos do Residencial (VOX-30): as ruas das casas cheias dos dois lados, todas com casa
-- de verdade. Mesmo formato de RuaDasMansoes: trechos da rua, de `s0` a `s1`, do lado de fora
-- (`lado` 1) ou do outro (-1); aqui cada terreno diz também em que `via` fica.
--
-- O cruzamento das Ruas das Casas 2 e 4 tem a área verde do bairro (lote "area-verde").

local RuaDasMansoes = require(script.Parent.RuaDasMansoes)

export type Terreno = RuaDasMansoes.Terreno & { via: string }

local Ruas = {}

Ruas.TERRENOS = {} :: { Terreno }

local function fila(via: string, lado: number, fundo: number, cortes: { number }, notas: { string })
	for i, nota in notas do
		local n = #Ruas.TERRENOS + 1
		table.insert(Ruas.TERRENOS, {
			id = "casa-" .. n,
			nome = "Casa " .. n,
			via = via,
			s0 = cortes[i],
			s1 = cortes[i + 1],
			lado = lado,
			fundo = fundo,
			nota = nota,
		})
	end
end

local SIMPLES, MEDIA = "casa simples, garagem para 1", "casa média, garagem para 2"

-- 1 a 5: lado do mar da Rua das Casas 1 (com um vão na dobra da rua); 6: do outro lado
fila("Rua das Casas 1", 1, 62, { 44, 101, 157, 215 }, { MEDIA, MEDIA, MEDIA })
fila("Rua das Casas 1", 1, 62, { 230, 276, 322 }, { SIMPLES, SIMPLES })
fila("Rua das Casas 1", -1, 58, { 88, 138 }, { MEDIA })
-- 7 e 8: ao lado da área verde; 9 a 13: do outro lado da Rua das Casas 2
fila("Rua das Casas 2", 1, 60, { 226, 273, 320 }, { SIMPLES, SIMPLES })
fila("Rua das Casas 2", -1, 58, { 0, 41, 82 }, { SIMPLES, SIMPLES })
fila("Rua das Casas 2", -1, 62, { 154, 214, 260, 320 }, { MEDIA, SIMPLES, MEDIA })
-- 14 a 19: Rua das Casas 3
fila("Rua das Casas 3", 1, 46, { 78, 145 }, { SIMPLES })
fila("Rua das Casas 3", 1, 42, { 198, 239, 280 }, { SIMPLES, SIMPLES })
fila("Rua das Casas 3", -1, 58, { 62, 106, 150 }, { SIMPLES, SIMPLES })
fila("Rua das Casas 3", -1, 58, { 235, 286 }, { SIMPLES })
-- 20 a 23: Rua das Casas 4
fila("Rua das Casas 4", 1, 58, { 86, 128 }, { SIMPLES })
fila("Rua das Casas 4", -1, 56, { 83, 125, 167 }, { SIMPLES, SIMPLES })
fila("Rua das Casas 4", -1, 48, { 167, 208 }, { SIMPLES })

return Ruas
