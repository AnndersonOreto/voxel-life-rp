--!strict
-- Os terrenos das Casas da Encosta (VOX-30), na beira do vale da Estrada da Montanha, já no
-- alto: a frente dá para a estrada e os fundos para a cidade e o mar. Mesmo formato de
-- RuaDasMansoes: trechos da via, de `s0` a `s1`. Nos vãos entre eles fica a mata.

local RuaDasMansoes = require(script.Parent.RuaDasMansoes)

local function t(n: number, s0: number, s1: number, nota: string): RuaDasMansoes.Terreno
	return {
		id = "casa-encosta-" .. n,
		nome = "Casa da Encosta " .. n,
		s0 = s0,
		s1 = s1,
		lado = -1,
		fundo = 52,
		nota = nota,
	}
end

local Estrada = {}

Estrada.VIA = "Estrada da Montanha"

Estrada.TERRENOS = {
	t(1, 328, 398, "cabana de toras, térrea"),
	t(2, 398, 458, "chalé alpino, pedra embaixo e madeira em cima"),
	t(3, 469, 533, "chalé em A, telhado até perto do chão"),
	t(4, 533, 592, "madeira escura, duas empenas"),
	t(5, 602, 662, "madeira clara e telhado vermelho, com alpendre"),
} :: { RuaDasMansoes.Terreno }

return Estrada
