export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly retryable = false,
  ) {
    super(message)
  }
}

export function errorBody(error: ApiError, requestId: string) {
  return {
    code: error.code,
    message: error.message,
    requestId,
    retryable: error.retryable,
  }
}
