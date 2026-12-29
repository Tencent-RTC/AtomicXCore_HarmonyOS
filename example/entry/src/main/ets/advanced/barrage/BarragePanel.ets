/// <reference lib="es2022.intl" />

import { BarrageState, BarrageStore, BarrageType, LiveAudienceStore, LiveUserInfo } from '@tencentcloud/atomicxcore'
import { CommentEditor } from '../../common/ui/CommentEditor'
import { ExampleDataObserver } from '../../common/ExampleDataObserver'
import { CommentRow, CommentList } from '../../common/ui/CommentList'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'

// Use the same user-perceived character limit as iOS, including combined emoji.
export function isValidCommentLength(text: string): boolean {
  return text.length > 0 && Array.from(new Intl.Segmenter().segment(text)).length <= 200
}

@Component
export struct BarragePanel {
  @ObjectLink room: LiveRoom
  @State private state: BarrageState = new BarrageState()
  @State private messages: CommentRow[] = []
  @State private banned: boolean = false
  @State private input: string = ''
  @State private busy: boolean = false
  @State private error: string = ''
  @State private sent: boolean = false
  private store?: BarrageStore
  private unsubscribe: Array<() => void> = []

  aboutToAppear(): void {
    this.store = BarrageStore.create(this.room.liveID)
    this.state = this.store.barrageState
    const banned = LiveAudienceStore.create(this.room.liveID).liveAudienceState.messageBannedUserList
    const readBans = (): void => {
      this.banned = banned.getAllData().some((user: LiveUserInfo) => user.userID === this.room.userID)
    }
    this.unsubscribe = [
      ExampleDataObserver.observe(this.state.messageList, () => this.refreshComments()),
      ExampleDataObserver.observe(banned, readBans)
    ]
    this.room.onStop = () => this.stopObservingComments()
    this.refreshComments()
    readBans()
  }

  private stopObservingComments(): void {
    this.unsubscribe.forEach((remove: () => void) => remove())
    this.unsubscribe = []
    this.store = undefined
    this.state = new BarrageState()
  }

  private refreshComments(): void {
    const list = this.state.messageList
    const recent: CommentRow[] = []
    for (let index = list.totalCount() - 1; index >= 0 && recent.length < 100; index--) {
      const item = list.getData(index)
      if (item?.messageType === BarrageType.TEXT && (!item.liveID || item.liveID === this.room.liveID)) {
        // The SDK can append messages with the same sequence, including repeated text.
        recent.push(new CommentRow(item.sender.userName || item.sender.userID, item.textContent, index))
      }
    }
    this.messages = recent.reverse()
  }

  private isMuted(): boolean {
    return this.state.isMessageDisable || this.banned
  }

  private canSend(): boolean {
    return this.room.available && !this.busy && !this.isMuted()
  }

  private async sendTextMessage(): Promise<void> {
    const store = this.store
    if (!store || !this.canSend()) {
      return
    }
    const original = this.input
    const text = original.trim()
    this.sent = false
    if (!isValidCommentLength(text)) {
      this.error = tr($r('app.string.barrage_invalid_text'))
      return
    }
    this.error = ''
    this.busy = true
    try {
      await store.sendTextMessage(text, new Map<string, string>())
      if (this.store === store) {
        this.sent = true
        if (this.input === original) {
          this.input = ''
        }
      }
    } catch (err) {
      if (this.store === store) {
        this.error = failure(err as Error)
      }
    } finally {
      if (this.store === store) {
        this.busy = false
      }
    }
  }

  build() {
    Column({ space: 8 }) {
      CommentList({ title: this.isMuted() ?
        $r('app.string.barrage_disabled') : $r('app.string.barrage_messages'), items: this.messages })
        .layoutWeight(1).width('100%')
      CommentEditor({ text: this.input, muted: this.isMuted(), busy: this.busy,
        available: this.canSend(), error: this.error, sent: this.sent, send: () => this.sendTextMessage(),
        edit: (text: string) => {
          this.error = ''
          this.input = text
          this.sent = false
        } })
    }.width('100%').height('100%')
  }
}
