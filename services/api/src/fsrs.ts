/**
 * FSRS-4.5 (Free Spaced Repetition Scheduler) with the published default weights.
 *
 * Ratings: 1 Again, 2 Hard, 3 Good, 4 Easy. A card has a stability S (days for recall to fall to 90%)
 * and a difficulty D in [1, 10].
 *
 *   R(t, S)     = (1 + FACTOR * t / S) ^ DECAY            DECAY = -0.5, FACTOR = 19/81, so R(S, S) = 0.9
 *   interval    = S / FACTOR * (r ^ (1 / DECAY) - 1)      for desired retention r
 *   S0(G)       = w[G - 1]
 *   D0(G)       = w4 - (G - 3) * w5
 *   D'          = w7 * D0(3) + (1 - w7) * (D - w6 * (G - 3))
 *   S' (recall) = S * (1 + e^w8 * (11 - D) * S^-w9 * (e^(w10 * (1 - R)) - 1) * hard * easy)
 *               hard = w15 when G = 2, easy = w16 when G = 4, otherwise 1
 *   S' (lapse)  = w11 * D^-w12 * ((S + 1)^w13 - 1) * e^(w14 * (1 - R))
 *
 * Elapsed time is fractional days between the two review timestamps. Intervals are whole days, at least one.
 */
export type Rating = 1 | 2 | 3 | 4

export const defaultWeights: readonly number[] = [
  0.5701, 1.4436, 4.1386, 10.9355, 5.1443, 1.2006, 0.8627, 0.0362, 1.629, 0.1342, 1.0166, 2.1174, 0.0839, 0.3204, 1.4676, 0.219, 2.8237,
]

export const decay = -0.5
export const factor = 19 / 81
export const dayMs = 86_400_000

export interface Card {
  stability: number
  difficulty: number
  reps: number
  lapses: number
  lastReview: number
  due: number
}

export interface Options {
  weights?: readonly number[]
  retention?: number
  maxIntervalDays?: number
}

export function isRating(value: unknown): value is Rating {
  return value === 1 || value === 2 || value === 3 || value === 4
}

export function retrievability(elapsedDays: number, stability: number) {
  return (1 + (factor * Math.max(0, elapsedDays)) / stability) ** decay
}

export function intervalDays(stability: number, retention = 0.9, maxIntervalDays = 36_500) {
  const days = (stability / factor) * (retention ** (1 / decay) - 1)
  return Math.min(maxIntervalDays, Math.max(1, Math.round(days)))
}

export function initialStability(rating: Rating, weights = defaultWeights) {
  return Math.max(0.1, weights[rating - 1]!)
}

export function initialDifficulty(rating: Rating, weights = defaultWeights) {
  return clamp(weights[4]! - (rating - 3) * weights[5]!, 1, 10)
}

export function nextDifficulty(difficulty: number, rating: Rating, weights = defaultWeights) {
  const stepped = difficulty - weights[6]! * (rating - 3)
  return clamp(weights[7]! * initialDifficulty(3, weights) + (1 - weights[7]!) * stepped, 1, 10)
}

export function recallStability(difficulty: number, stability: number, recall: number, rating: Rating, weights = defaultWeights) {
  const hard = rating === 2 ? weights[15]! : 1
  const easy = rating === 4 ? weights[16]! : 1
  const gain = Math.exp(weights[8]!) * (11 - difficulty) * stability ** -weights[9]! * (Math.exp((1 - recall) * weights[10]!) - 1) * hard * easy
  return stability * (1 + gain)
}

export function lapseStability(difficulty: number, stability: number, recall: number, weights = defaultWeights) {
  const next = weights[11]! * difficulty ** -weights[12]! * ((stability + 1) ** weights[13]! - 1) * Math.exp((1 - recall) * weights[14]!)
  return Math.max(0.1, next)
}

export function review(card: Card | null, rating: Rating, at: number, options: Options = {}): Card {
  const weights = options.weights ?? defaultWeights
  const schedule = (stability: number) => at + intervalDays(stability, options.retention, options.maxIntervalDays) * dayMs
  if (!card) {
    const stability = initialStability(rating, weights)
    return { stability, difficulty: initialDifficulty(rating, weights), reps: 1, lapses: 0, lastReview: at, due: schedule(stability) }
  }
  const recall = retrievability((at - card.lastReview) / dayMs, card.stability)
  const lapsed = rating === 1
  const stability = lapsed
    ? lapseStability(card.difficulty, card.stability, recall, weights)
    : recallStability(card.difficulty, card.stability, recall, rating, weights)
  return {
    stability,
    difficulty: nextDifficulty(card.difficulty, rating, weights),
    reps: card.reps + 1,
    lapses: card.lapses + (lapsed ? 1 : 0),
    lastReview: at,
    due: schedule(stability),
  }
}

function clamp(value: number, min: number, max: number) {
  return Math.min(max, Math.max(min, value))
}
