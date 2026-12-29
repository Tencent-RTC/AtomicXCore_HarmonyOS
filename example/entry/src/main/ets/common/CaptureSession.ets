import { common } from '@kit.AbilityKit'
import { DeviceInfo, DeviceState, DeviceStatus, DeviceStore, ErrorInfo } from '@tencentcloud/atomicxcore'
import { CaptureKind, ExampleDeviceOwnership } from './ExampleDeviceOwnership'
import { deviceName, hasPermission, requestPermission } from './ExamplePermissions'
import { failure, tr } from './Localization'

export function otherCamera(state: DeviceState): DeviceInfo | undefined {
  const id = state.currentCamera.deviceId
  if (state.cameraStatus !== DeviceStatus.on || !id) {
    return undefined
  }
  return state.cameraList.find((camera: DeviceInfo) => !!camera.deviceId && camera.deviceId !== id)
}

// Pages supply the device calls. A permission sheet can pause the ability while a request is pending.
@Observed
export class CaptureSession {
  private context?: common.UIAbilityContext
  private owner?: ExampleDeviceOwnership
  private permissionPrompt?: Promise<boolean>
  private pending: Map<CaptureKind, Promise<void>> = new Map()
  private wants: Set<CaptureKind> = new Set()
  private suspension: number = 0
  frontCamera: boolean = true
  cameraBusy: boolean = false
  micBusy: boolean = false
  active: boolean = false
  cameraError: string = ''
  micError: string = ''
  openLocalCamera: () => Promise<void> = () => DeviceStore.shared().openLocalCamera(true)
  closeCamera: () => void = () => DeviceStore.shared().closeLocalCamera()
  openLocalMicrophone: () => Promise<void> = () => DeviceStore.shared().openLocalMicrophone()
  closeMicrophone: () => void = () => DeviceStore.shared().closeLocalMicrophone()
  allowed: (kind: CaptureKind) => boolean = () => true

  acquire(context: common.UIAbilityContext, camera: boolean, microphone: boolean): void {
    this.context = context
    this.owner = new ExampleDeviceOwnership((kind: CaptureKind) => this.restoreDevice(kind))
    if (camera) {
      this.wants.add(CaptureKind.camera)
    }
    if (microphone) {
      this.wants.add(CaptureKind.microphone)
    }
  }

  get ownsDevices(): boolean {
    return this.owner?.current === true
  }

  private needsDevice(kind: CaptureKind): boolean {
    return this.active && this.ownsDevices && this.wants.has(kind) && this.allowed(kind)
  }

  async resume(): Promise<void> {
    if (!this.ownsDevices) {
      return
    }
    this.active = true
    await Promise.all([this.requestOpen(CaptureKind.camera), this.requestOpen(CaptureKind.microphone)])
  }

  toggleDevice(kind: CaptureKind, on: boolean): void {
    if (!this.ownsDevices) {
      return
    }
    if (on) {
      this.wants.add(kind)
      this.requestOpen(kind)
    } else {
      this.wants.delete(kind)
      this.closeDevice(kind)
    }
  }

  private closeDevice(kind: CaptureKind): void {
    if (kind === CaptureKind.camera) {
      this.closeCamera()
    } else {
      this.closeMicrophone()
    }
  }

  private async requestOpen(kind: CaptureKind): Promise<void> {
    const owner = this.owner
    if (!owner || !this.context || !this.needsDevice(kind)) {
      return
    }
    const pending = this.pending.get(kind)
    if (pending) {
      return pending
    }
    owner.begin(kind)
    this.setOpening(kind, true)
    const request = this.openAuthorizedDevice(kind, this.context)
    this.pending.set(kind, request)
    try {
      await request
    } finally {
      this.pending.delete(kind)
      this.setOpening(kind, false)
      owner.finish(kind)
    }
  }

  private async openAuthorizedDevice(kind: CaptureKind, context: common.UIAbilityContext): Promise<void> {
    this.showDeviceError(kind, '')
    try {
      // Serialize system prompts, but let the two devices finish opening independently.
      if (this.permissionPrompt) {
        await this.permissionPrompt.catch(() => false)
        if (!this.needsDevice(kind)) {
          return
        }
      }
      this.permissionPrompt = requestPermission(context, kind)
      const granted = await this.permissionPrompt.finally(() => this.permissionPrompt = undefined)
      if (!this.needsDevice(kind)) {
        return
      }
      if (!granted) {
        this.wants.delete(kind)
        this.showDeviceError(kind, tr($r('app.string.device_control_permission_denied'), deviceName(kind)))
        return
      }
      const started = this.suspension
      try {
        if (kind === CaptureKind.camera) {
          await this.openLocalCamera()
        } else {
          await this.openLocalMicrophone()
        }
      } finally {
        if (!this.needsDevice(kind) || started !== this.suspension) {
          ExampleDeviceOwnership.reconcile(kind, () => this.closeDevice(kind))
        }
      }
    } catch (err) {
      if (this.needsDevice(kind)) {
        const error = err as ErrorInfo
        this.showDeviceError(kind, typeof error.code === 'number' ?
          tr($r('app.string.start_live_capture_start_failed'), deviceName(kind), error.code, error.message) :
          failure(err as Error))
      }
    }
  }

  private restoreDevice(kind: CaptureKind): void {
    if (!this.needsDevice(kind) || !this.context || !hasPermission(this.context, kind)) {
      this.closeDevice(kind)
      return
    }
    const state = DeviceStore.shared().state
    const status = kind === CaptureKind.camera ? state.cameraStatus : state.microphoneStatus
    if (status === DeviceStatus.off) {
      this.requestOpen(kind)
    } else if (kind === CaptureKind.camera && state.isFrontCamera !== this.frontCamera) {
      const camera = otherCamera(state as DeviceState)
      if (camera) {
        DeviceStore.shared().setCurrentCamera(camera)
      }
    }
  }

  private setOpening(kind: CaptureKind, busy: boolean): void {
    if (kind === CaptureKind.camera) {
      this.cameraBusy = busy
    } else {
      this.micBusy = busy
    }
  }

  private showDeviceError(kind: CaptureKind, message: string): void {
    if (kind === CaptureKind.camera) {
      this.cameraError = message
    } else {
      this.micError = message
    }
  }

  suspend(): void {
    if (!this.active) {
      return
    }
    this.active = false
    this.suspension++
    if (this.ownsDevices) {
      this.wants.forEach((kind: CaptureKind) => this.closeDevice(kind))
    }
  }

  release(): void {
    this.suspend()
    this.owner?.release()
    this.context = undefined
    this.wants.clear()
  }
}
