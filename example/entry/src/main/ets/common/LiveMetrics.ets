// Show only values reported by the SDK. A real zero is different from a missing sample.
export function metric(value?: number): string {
  return value !== undefined && Number.isFinite(value) ? value.toString() : '—'
}
