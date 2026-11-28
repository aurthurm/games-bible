export const flatRule = 1
export const speedRule = 2
export const flatPoints = 100
export const speedMaxPoints = 1000

/** Rule 2: a correct answer is worth 1000 at the moment the round opens, falling linearly to 500 at the deadline. */
export function roomPoints(rule: number, elapsedMs: number, limitMs: number) {
  if (rule < speedRule || limitMs <= 0) return flatPoints
  const spent = Math.min(1, Math.max(0, elapsedMs / limitMs))
  return Math.round(speedMaxPoints * (1 - spent / 2))
}
