import { util } from '@kit.ArkTS'
import { tr } from './Localization'

export function liveIDError(id: string): string {
  const reason = invalidIDReason(id)
  return reason ? tr(reason) : ''
}

function invalidIDReason(id: string): Resource | undefined {
  if (!id || new util.TextEncoder().encodeInto(id).byteLength > 48) {
    return $r('app.string.common_invalid_live_id')
  }
  return id.includes('?') ? $r('app.string.common_invalid_live_id_question_mark') : undefined
}

export function hostLiveID(userID: string): string {
  const id = 'live_' + userID
  return invalidIDReason(id) ? 'live_' + util.generateRandomUUID(true) : id
}
