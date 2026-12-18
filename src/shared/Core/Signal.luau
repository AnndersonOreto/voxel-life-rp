--!strict
-- Evento simples para a API pública dos módulos.
-- Uso: Hello.Greeted = Signal.new(); Hello.Greeted:Connect(function(player) ... end); Hello.Greeted:Fire(player)
-- Cada ouvinte roda na sua própria thread: um ouvinte com erro não impede os outros.

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal = {
	Connect: (self: Signal, handler: (...any) -> ()) -> Connection,
	Once: (self: Signal, handler: (...any) -> ()) -> Connection,
	Fire: (self: Signal, ...any) -> (),
	Wait: (self: Signal) -> ...any,
	DisconnectAll: (self: Signal) -> (),
}

type Listener = {
	handler: (...any) -> (),
	connection: Connection,
}

local Signal = {}

function Signal.new(): Signal
	local listeners: { Listener } = {}

	local self = {} :: Signal

	local function remove(listener: Listener)
		local index = table.find(listeners, listener)
		if index then
			table.remove(listeners, index)
		end
	end

	function self.Connect(_: Signal, handler: (...any) -> ()): Connection
		local listener: Listener
		local connection = { Connected = true } :: Connection
		function connection.Disconnect(conn: Connection)
			if conn.Connected then
				conn.Connected = false
				remove(listener)
			end
		end
		listener = { handler = handler, connection = connection }
		table.insert(listeners, listener)
		return connection
	end

	function self.Once(this: Signal, handler: (...any) -> ()): Connection
		local connection: Connection
		connection = this:Connect(function(...)
			connection:Disconnect()
			handler(...)
		end)
		return connection
	end

	function self.Fire(_: Signal, ...: any)
		-- Copia a lista: um ouvinte pode se desconectar durante o disparo.
		for _, listener in table.clone(listeners) do
			if listener.connection.Connected then
				task.spawn(listener.handler, ...)
			end
		end
	end

	function self.Wait(this: Signal): ...any
		local thread = coroutine.running()
		this:Once(function(...)
			task.spawn(thread, ...)
		end)
		return coroutine.yield()
	end

	function self.DisconnectAll(_: Signal)
		for _, listener in table.clone(listeners) do
			listener.connection:Disconnect()
		end
	end

	return self
end

return Signal
