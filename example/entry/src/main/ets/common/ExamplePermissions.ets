import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit'
import { CaptureKind } from './ExampleDeviceOwnership'
import { tr } from './Localization'

export function deviceName(kind: CaptureKind): string {
  return tr(kind === CaptureKind.camera ? $r('app.string.common_camera') : $r('app.string.common_microphone'))
}

function permission(kind: CaptureKind): Permissions {
  return kind === CaptureKind.camera ? 'ohos.permission.CAMERA' : 'ohos.permission.MICROPHONE'
}

export function hasPermission(context: common.UIAbilityContext, kind: CaptureKind): boolean {
  try {
    return abilityAccessCtrl.createAtManager().checkAccessTokenSync(context.applicationInfo.accessTokenId,
      permission(kind)) === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED
  } catch {
    return false
  }
}

export async function requestPermission(context: common.UIAbilityContext, kind: CaptureKind): Promise<boolean> {
  if (hasPermission(context, kind)) {
    return true
  }
  const access = abilityAccessCtrl.createAtManager()
  try {
    const result = await access.requestPermissionsFromUser(context, [permission(kind)])
    if (result.authResults[0] === -2) {
      throw new Error(tr($r('app.string.common_device_restricted'), deviceName(kind)))
    }
  } catch (err) {
    // Settings may already have granted access while the permission sheet was dismissed.
    if (!hasPermission(context, kind)) {
      throw err as Error
    }
  }
  return hasPermission(context, kind)
}
