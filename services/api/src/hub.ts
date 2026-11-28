export interface LiveEvent {
  type: string
  roomId: string
  sequence: number
  payload: Record<string, unknown>
}

interface LiveSocket {
  playerId: string
  send: (data: string) => void
  close?: (code?: number, reason?: string) => void
}

/** In-process fan-out. The event rows are the durable log; this map only reaches sockets on this process. */
export class Hub {
  private sockets = new Map<string, Set<LiveSocket>>()

  join(roomId: string, socket: LiveSocket) {
    const room = this.sockets.get(roomId) ?? new Set<LiveSocket>()
    room.add(socket)
    this.sockets.set(roomId, room)
    return () => {
      room.delete(socket)
      if (room.size === 0) this.sockets.delete(roomId)
    }
  }

  drop(roomId: string, playerId: string) {
    const room = this.sockets.get(roomId)
    if (!room) return
    for (const socket of [...room]) {
      if (socket.playerId !== playerId) continue
      room.delete(socket)
      try {
        socket.close?.(4403, 'You are no longer in this room.')
      } catch {
        continue
      }
    }
    if (room.size === 0) this.sockets.delete(roomId)
  }

  connected(roomId: string, playerId: string) {
    const room = this.sockets.get(roomId)
    if (!room) return false
    for (const socket of room) if (socket.playerId === playerId) return true
    return false
  }

  publish(event: LiveEvent) {
    const room = this.sockets.get(event.roomId)
    if (!room) return
    const raw = JSON.stringify(event)
    for (const socket of room) {
      try {
        socket.send(raw)
      } catch {
        room.delete(socket)
      }
    }
  }
}
