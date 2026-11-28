import assert from 'node:assert/strict'

type Requester = { request: (input: string, init?: RequestInit) => Response | Promise<Response> }

export async function post(app: Requester, path: string, token: string | undefined, body?: unknown, headers: Record<string, string> = {}) {
  const init = new Headers({ 'content-type': 'application/json', ...headers })
  if (token) init.set('authorization', `Bearer ${token}`)
  const response = await app.request(path, { method: 'POST', headers: init, body: body === undefined ? undefined : JSON.stringify(body) })
  const text = await response.text()
  return { status: response.status, body: text ? (JSON.parse(text) as Record<string, any>) : {}, text }
}

export async function get(app: Requester, path: string, token?: string) {
  const init = new Headers()
  if (token) init.set('authorization', `Bearer ${token}`)
  const response = await app.request(path, { headers: init })
  const text = await response.text()
  return { status: response.status, body: text ? (JSON.parse(text) as Record<string, any>) : {}, text }
}

export async function signIn(app: Requester, name: string, headers: Record<string, string> = {}) {
  const created = await post(app, '/v1/players', undefined, { displayName: name }, headers)
  assert.equal(created.status, 201)
  return created.body as { playerId: string; token: string }
}
