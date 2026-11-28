export interface SuppliedVerse {
  verseId: string
  reference: string
  text: string
}

export interface ReflectResult {
  available: boolean
  graded: boolean
  coveredVerseIds: string[]
  references: string[]
  comment: string
  xp: number
}

const unconfigured = 'OpenAI is not configured. Your words are not graded.'
const unfinished = 'The word check did not finish. Your words were not graded.'

export async function reflectOnWords(options: {
  apiKey: string | undefined
  model: string
  words: string
  supplied: SuppliedVerse[]
  fetchImpl?: typeof fetch
  timeoutMs?: number
}): Promise<ReflectResult> {
  const words = options.words.trim()
  if (!options.apiKey) {
    return { available: false, graded: false, coveredVerseIds: [], references: [], comment: unconfigured, xp: 0 }
  }
  if (words.length < 12 || distinctWords(words) < 4 || options.supplied.length === 0) {
    return {
      available: true,
      graded: false,
      coveredVerseIds: [],
      references: [],
      comment: 'Write a little more. A short note is not graded.',
      xp: 0,
    }
  }
  const allowed = new Map(options.supplied.map((verse) => [verse.verseId, verse]))
  try {
    const response = await (options.fetchImpl ?? fetch)('https://api.openai.com/v1/chat/completions', {
      method: 'POST',
      signal: AbortSignal.timeout(options.timeoutMs ?? 8000),
      headers: {
        authorization: `Bearer ${options.apiKey}`,
        'content-type': 'application/json',
      },
      body: JSON.stringify({
        model: options.model,
        temperature: 0,
        response_format: { type: 'json_object' },
        messages: [
          {
            role: 'system',
            content:
              'You compare a player\'s own words with supplied sentences. Do not write, quote, or paraphrase scripture. Do not invent a verse id. Reply with JSON {"coveredVerseIds":[],"comment":""}. coveredVerseIds may contain only ids from the supplied list. comment is a short note and must not contain a Bible sentence.',
          },
          {
            role: 'user',
            content: JSON.stringify({
              supplied: options.supplied.map((verse) => ({
                verseId: verse.verseId,
                reference: verse.reference,
                text: verse.text,
              })),
              words,
            }),
          },
        ],
      }),
    })
    if (!response.ok) {
      return { available: true, graded: false, coveredVerseIds: [], references: [], comment: unfinished, xp: 0 }
    }
    const body = (await response.json()) as { choices?: { message?: { content?: string } }[] }
    const content = body.choices?.[0]?.message?.content ?? ''
    const parsed = JSON.parse(content) as { coveredVerseIds?: unknown; comment?: unknown }
    const covered = [
      ...new Set(
        (Array.isArray(parsed.coveredVerseIds) ? parsed.coveredVerseIds : []).filter(
          (id): id is string => typeof id === 'string' && allowed.has(id),
        ),
      ),
    ]
    const references = covered.map((id) => allowed.get(id)!.reference)
    return {
      available: true,
      graded: true,
      coveredVerseIds: covered,
      references,
      comment: safeComment(typeof parsed.comment === 'string' ? parsed.comment : '', options.supplied.map((verse) => verse.text)),
      xp: covered.length > 0 ? 100 : 0,
    }
  } catch {
    return { available: true, graded: false, coveredVerseIds: [], references: [], comment: unfinished, xp: 0 }
  }
}

function distinctWords(words: string) {
  return new Set(words.toLowerCase().match(/[\p{L}']+/gu) ?? []).size
}

export function safeComment(comment: string, supplied: string[]) {
  const cleaned = comment.replace(/\s+/g, ' ').trim().slice(0, 280)
  if (!cleaned) return 'Compared with the supplied verse only.'
  const sentences = cleaned.split(/(?<=[.!?])\s+/)
  const kept = sentences.filter((sentence) => {
    const suspect = /\b(thou|thee|unto|saith|behold)\b/i.test(sentence)
    if (!suspect) return true
    return supplied.some((text) => text.includes(sentence.replace(/[.!?]+$/, '').trim()))
  })
  const result = kept.join(' ').trim()
  return result || 'Compared with the supplied verse only.'
}
