export enum CaptureKind {
  camera,
  microphone
}

// A page owns the devices, never an individual delayed Promise.
export class ExampleDeviceOwnership {
  private static owner?: ExampleDeviceOwnership
  private restore?: (kind: CaptureKind) => void
  private opening: Set<CaptureKind> = new Set()
  private deferred: Set<CaptureKind> = new Set()

  constructor(restore: (kind: CaptureKind) => void) {
    this.restore = restore
    ExampleDeviceOwnership.owner = this
  }

  get current(): boolean {
    return ExampleDeviceOwnership.owner === this
  }

  begin(kind: CaptureKind): void {
    this.opening.add(kind)
  }

  finish(kind: CaptureKind): void {
    this.opening.delete(kind)
    if (this.current && this.deferred.delete(kind)) {
      this.restore?.(kind)
    }
  }

  static reconcile(kind: CaptureKind, unowned: () => void): void {
    const owner = ExampleDeviceOwnership.owner
    if (!owner) {
      unowned()
    } else if (owner.opening.has(kind)) {
      owner.deferred.add(kind)
    } else {
      owner.restore?.(kind)
    }
  }

  release(): void {
    if (this.current) {
      ExampleDeviceOwnership.owner = undefined
    }
    this.restore = undefined
  }
}
