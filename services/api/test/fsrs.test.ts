import assert from 'node:assert/strict'
import { test } from 'node:test'

import { type Card, dayMs, decay, defaultWeights, factor, initialDifficulty, initialStability, intervalDays, nextDifficulty, retrievability, review } from '../src/fsrs.ts'

const start = Date.parse('2026-11-01T08:00:00Z')

function near(actual: number, expected: number, tolerance = 0.01) {
  assert.ok(Math.abs(actual - expected) <= tolerance, `${actual} is not within ${tolerance} of ${expected}`)
}

test('the forgetting curve is 90 percent when the elapsed time equals the stability', () => {
  assert.equal(decay, -0.5)
  near(factor, 19 / 81, 1e-12)
  near(retrievability(0, 5), 1, 1e-12)
  near(retrievability(5, 5), 0.9, 1e-12)
  near(retrievability(50, 5), 0.5, 0.1)
  assert.ok(retrievability(10, 5) < retrievability(2, 5))
})

test('intervals invert the curve and stay between one day and the maximum', () => {
  assert.equal(intervalDays(10), 10)
  assert.equal(intervalDays(10, 0.8), 24)
  assert.equal(intervalDays(0.2), 1)
  assert.equal(intervalDays(1_000_000, 0.9, 365), 365)
  for (const stability of [1, 4, 30, 200]) near(retrievability(intervalDays(stability), stability), 0.9, 0.06)
})

test('the first review seeds stability and difficulty from the first rating', () => {
  assert.deepEqual([1, 2, 3, 4].map((rating) => initialStability(rating as 1 | 2 | 3 | 4)), [0.5701, 1.4436, 4.1386, 10.9355])
  near(initialDifficulty(3), 5.1443, 1e-9)
  near(initialDifficulty(1), 5.1443 + 2 * 1.2006, 1e-9)
  near(initialDifficulty(4), 5.1443 - 1.2006, 1e-9)
  const card = review(null, 3, start)
  near(card.stability, 4.1386, 1e-9)
  assert.equal(card.reps, 1)
  assert.equal(card.lapses, 0)
  assert.equal(card.lastReview, start)
  assert.equal(card.due, start + 4 * dayMs)
  assert.equal(review(null, 1, start).due, start + dayMs)
  assert.equal(review(null, 4, start).due, start + 11 * dayMs)
})

test('a good review at the due time grows stability by the published formula', () => {
  const first = review(null, 3, start)
  const second = review(first, 3, first.due)
  near(second.stability, 14.74, 0.02)
  near(second.difficulty, 5.1443, 1e-9)
  assert.equal(second.reps, 2)
  assert.equal(second.lapses, 0)
  assert.ok(second.due > first.due)
})

test('ratings order the next stability: easy over good over hard', () => {
  const first = review(null, 3, start)
  const at = first.due
  const hard = review(first, 2, at).stability
  const good = review(first, 3, at).stability
  const easy = review(first, 4, at).stability
  assert.ok(hard < good && good < easy)
  assert.ok(hard > first.stability)
})

test('a lapse drops stability, counts the lapse and raises difficulty', () => {
  const first = review(null, 3, start)
  const grown = review(first, 3, first.due)
  const lapsed = review(grown, 1, grown.due)
  assert.ok(lapsed.stability < grown.stability)
  assert.equal(lapsed.lapses, 1)
  assert.ok(lapsed.difficulty > grown.difficulty)
  near(lapsed.stability, 3.04, 0.02)
})

test('reviewing late earns more stability than reviewing on time', () => {
  const first = review(null, 3, start)
  const onTime = review(first, 3, first.due).stability
  const late = review(first, 3, first.due + 10 * dayMs).stability
  assert.ok(late > onTime)
})

test('difficulty stays within 1 and 10 however the ratings go', () => {
  let card: Card | null = null
  let at = start
  for (let step = 0; step < 40; step += 1) {
    card = review(card, 1, at)
    at += dayMs
    assert.ok(card.difficulty >= 1 && card.difficulty <= 10)
  }
  assert.equal(card!.difficulty, 10)
  for (let step = 0; step < 60; step += 1) card = { ...card!, difficulty: nextDifficulty(card!.difficulty, 4) }
  assert.equal(card!.difficulty, 1)
})

test('weights and retention can be replaced', () => {
  assert.equal(defaultWeights.length, 17)
  const strict = review(null, 3, start, { retention: 0.97 })
  const loose = review(null, 3, start, { retention: 0.8 })
  assert.ok(strict.due < loose.due)
  const capped = review(null, 4, start, { maxIntervalDays: 3 })
  assert.equal(capped.due, start + 3 * dayMs)
})
