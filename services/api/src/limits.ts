import { ApiError } from './errors.js'

export type Clock = () => number

interface Entry {
  stamps: number[]
  windowMs: number
}

export class RateLimiter {
  private hits = new Map<string, Entry>()
  private swept: number

  constructor(
    private readonly clock: Clock = Date.now,
    private readonly sweepEveryMs = 60_000,
  ) {
    this.swept = clock()
  }

  take(key: string, max: number, windowMs: number) {
    const current = this.clock()
    this.evict(current)
    const recent = (this.hits.get(key)?.stamps ?? []).filter((stamp) => current - stamp < windowMs)
    if (recent.length >= max) {
      this.hits.set(key, { stamps: recent, windowMs })
      throw new ApiError(429, 'rate_limited', 'Wait a moment and try again.', true)
    }
    recent.push(current)
    this.hits.set(key, { stamps: recent, windowMs })
  }

  get size() {
    return this.hits.size
  }

  private evict(current: number) {
    if (current - this.swept < this.sweepEveryMs) return
    this.swept = current
    for (const [key, entry] of this.hits) {
      const last = entry.stamps.at(-1)
      if (last === undefined || current - last >= entry.windowMs) this.hits.delete(key)
    }
  }
}
