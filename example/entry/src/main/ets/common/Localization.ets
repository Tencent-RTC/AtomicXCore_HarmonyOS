import { resourceManager } from '@kit.LocalizationKit'
import { ErrorInfo } from '@tencentcloud/atomicxcore'

let resources: resourceManager.ResourceManager | undefined

export function setResources(value?: resourceManager.ResourceManager): void {
  resources = value
}

export function tr(key: Resource, ...args: (number | string)[]): string {
  try {
    return resources?.getStringSync(key.id, ...args) ?? ''
  } catch {
    // A late callback can outlive the ability's ResourceManager.
    return ''
  }
}

export function failure(error: Error, key: Resource = $r('app.string.room_feature_failed')): string {
  const code = (error as ErrorInfo).code
  if (typeof code === 'number') {
    return tr(key, code, error.message)
  }
  return error.message ? tr($r('app.string.common_error_text'), error.message) :
    tr($r('app.string.common_unknown_error'))
}
