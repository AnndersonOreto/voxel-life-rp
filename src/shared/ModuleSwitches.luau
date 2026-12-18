--!strict
-- Liga e desliga módulos. Um módulo que não aparece aqui segue o "enabled" do próprio
-- manifesto (ligado, se não disser nada).
-- O ajuste ao vivo, sem republicar, vem no VOX-6 (ConfigService).

local ModuleSwitches: { [string]: boolean } = {
	Hello = true,
}

return table.freeze(ModuleSwitches)
