--!strict
-- Minimal typed signal for in-process events between systems.

export type Connection = {
	Connected: boolean,
	Disconnect: (Connection) -> (),
}

export type Signal<T...> = {
	Connect: (Signal<T...>, (T...) -> ()) -> Connection,
	Once: (Signal<T...>, (T...) -> ()) -> Connection,
	Fire: (Signal<T...>, T...) -> (),
	DisconnectAll: (Signal<T...>) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local handlers: { [Connection]: (T...) -> () } = {}

	local function disconnect(connection: Connection)
		if connection.Connected then
			connection.Connected = false
			handlers[connection] = nil
		end
	end

	local function connect(_signal: Signal<T...>, fn: (T...) -> ()): Connection
		local connection = { Connected = true, Disconnect = disconnect } :: Connection
		handlers[connection] = fn
		return connection
	end

	local function once(signal: Signal<T...>, fn: (T...) -> ()): Connection
		local connection: Connection
		connection = connect(signal, function(...: T...)
			disconnect(connection)
			fn(...)
		end)
		return connection
	end

	local function fire(_signal: Signal<T...>, ...: T...)
		for connection, fn in table.clone(handlers) do
			if connection.Connected then
				task.spawn(fn, ...)
			end
		end
	end

	local function disconnectAll(_signal: Signal<T...>)
		for connection in handlers do
			connection.Connected = false
		end
		table.clear(handlers)
	end

	return {
		Connect = connect,
		Once = once,
		Fire = fire,
		DisconnectAll = disconnectAll,
	}
end

return Signal
