--!strict
-- Limite de chamadas por jogador ("balde de fichas").
-- Cada jogador começa com `limit` fichas; cada chamada gasta uma; elas voltam aos poucos,
-- `limit` fichas a cada `per` segundos. Sem fichas, a chamada é recusada.
-- O relógio é injetável para os testes.

export type RateLimiter = {
	allow: (self: RateLimiter, key: any) -> boolean,
	forget: (self: RateLimiter, key: any) -> (),
}

type Bucket = { tokens: number, updatedAt: number }

local RateLimiter = {}

function RateLimiter.new(limit: number, per: number, clock: (() -> number)?): RateLimiter
	assert(limit > 0 and per > 0, "RateLimiter: limit e per precisam ser maiores que zero")
	local now = clock or os.clock
	local refillPerSecond = limit / per
	local buckets: { [any]: Bucket } = {}

	local self = {} :: RateLimiter

	function self.allow(_: RateLimiter, key: any): boolean
		local time = now()
		local bucket = buckets[key]
		if bucket == nil then
			bucket = { tokens = limit, updatedAt = time }
			buckets[key] = bucket
		else
			local elapsed = math.max(0, time - bucket.updatedAt)
			bucket.tokens = math.min(limit, bucket.tokens + elapsed * refillPerSecond)
			bucket.updatedAt = time
		end
		if bucket.tokens >= 1 then
			bucket.tokens -= 1
			return true
		end
		return false
	end

	function self.forget(_: RateLimiter, key: any)
		buckets[key] = nil
	end

	return self
end

return RateLimiter
