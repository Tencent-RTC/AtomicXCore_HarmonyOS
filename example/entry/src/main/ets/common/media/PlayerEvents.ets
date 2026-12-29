import { EndedReason, KickedOutReason, PlayerCode, PlayerListener } from '@tencentcloud/atomicxcore'
import { tr } from '../Localization'

export function playerEvents(errorKey: Resource, ended: (reason: string) => void): PlayerListener {
  const listener = new PlayerListener()
  listener.playerError = (code: PlayerCode, message: string) => ended(tr(errorKey, code, message))
  listener.liveEnded = (reason: EndedReason) => {
    ended(tr(reason === EndedReason.ENDED_BY_HOST ?
      $r('app.string.watch_live_ended_by_host') : $r('app.string.watch_live_ended_by_server')))
  }
  listener.kickedOut = (_: KickedOutReason, message: string) => {
    ended(message || tr($r('app.string.watch_live_left_room')))
  }
  return listener
}
