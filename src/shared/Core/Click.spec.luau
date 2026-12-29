--!strict
-- Testes de quais botões têm o toque.

local Click = require(script.Parent.Click)

return function(t)
	local expect = t.expect

	t.test("Click: todo botão tem o toque, menos o mudo e os do Roblox", function()
		local root = Instance.new("Folder")
		local function button(screen: string): (Instance, Instance)
			local gui = Instance.new("Folder")
			gui.Name = screen
			gui.Parent = root
			local item = Instance.new("TextButton")
			item.Parent = gui
			return item, gui
		end
		local ours, gui = button("VoxelLoja")
		expect.equal(Click.sounds(ours, root), true)
		gui:SetAttribute(Click.MUTE, true)
		expect.equal(Click.sounds(ours, root), false)
		gui:SetAttribute(Click.MUTE, false)
		ours:SetAttribute(Click.MUTE, true)
		expect.equal(Click.sounds(ours, root), false)
		expect.equal(Click.sounds((button("TouchGui")), root), false)
		root:Destroy()
	end)
end
