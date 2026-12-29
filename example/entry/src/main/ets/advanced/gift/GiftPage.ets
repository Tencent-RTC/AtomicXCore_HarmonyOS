import { Gift, GiftCategory, GiftListener, GiftState, GiftStore, LiveUserInfo } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../../app/ExampleRoute'
import { StartLivePage } from '../../basic/startlive/StartLivePage'
import { ExampleDataObserver } from '../../common/ExampleDataObserver'
import { LiveChannelPage } from '../../common/LiveChannelPage'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'
import { ErrorText } from '../../common/ui/ErrorText'
import { GiftMenu, GiftOption } from '../../common/ui/GiftMenu'

@Component
export struct GiftPage {
  @Require route: ExampleRoute
  @State private host?: ExampleRoute = undefined

  private startHost(): void {
    this.host = new ExampleRoute(this.route.id, this.route.userID, () => {
      this.route.onBack = undefined
      this.host = undefined
    })
    this.route.onBack = () => this.host?.back()
    this.route.onInvalidate = () => this.host?.invalidate()
  }

  @Builder
  private receivePanel(room: LiveRoom) {
    GiftPanel({ room: room, host: true })
  }

  @Builder
  private sendPanel(room: LiveRoom) {
    GiftPanel({ room: room })
  }

  build() {
    if (this.host) {
      StartLivePage({ route: this.host, feature: this.receivePanel })
    } else {
      LiveChannelPage({ route: this.route, startHost: () => this.startHost(), feature: this.sendPanel })
    }
  }
}

@Component
struct GiftPanel {
  @ObjectLink room: LiveRoom
  host: boolean = false
  @State private state: GiftState = new GiftState()
  @State private options: GiftOption[] = []
  @State private busy: boolean = false
  @State private message: string = ''
  @State private error: string = ''
  private store?: GiftStore
  private unsubscribe?: () => void

  aboutToAppear(): void {
    this.store = GiftStore.create(this.room.liveID)
    this.store.setLanguage(tr($r('app.string.gift_language')))
    this.room.onStop = () => this.stopObservingGifts()
    if (this.host) {
      this.observeReceivedGifts(this.store)
    } else {
      this.state = this.store.giftState
      this.unsubscribe = ExampleDataObserver.observe(this.state.usableGifts, () => this.refreshGiftMenu())
      this.refreshUsableGifts()
    }
  }

  private observeReceivedGifts(store: GiftStore): void {
    this.message = tr($r('app.string.gift_waiting'))
    const listener = new GiftListener()
    listener.onReceiveGiftWithReceiver =
      (liveID: string, gift: Gift, count: number, sender: LiveUserInfo, receiver: LiveUserInfo) => {
        if (this.store && liveID === this.room.liveID && (!receiver?.userID || receiver.userID === this.room.userID)) {
          this.message = tr($r('app.string.gift_received'), sender.userName || sender.userID ||
            tr($r('app.string.gift_unknown_sender')), gift.name || gift.giftID, count)
        }
      }
    store.addGiftListener(listener)
    this.unsubscribe = () => store.removeGiftListener(listener)
  }

  private refreshUsableGifts(): void {
    this.runGiftRequest((store: GiftStore) => store.refreshUsableGifts(), () => this.refreshGiftMenu())
  }

  private refreshGiftMenu(): void {
    this.options = this.state.usableGifts.getAllData().flatMap((category: GiftCategory) =>
      category.giftList.filter((gift: Gift) => !!gift.giftID)
        .map((gift: Gift) => new GiftOption(gift.giftID, gift.name, gift.coins, category.name)))
  }

  private sendGift(giftID: string): void {
    const gift = this.options.find((option: GiftOption) => option.id === giftID)
    if (!gift || !this.state.isGiftEnabled) {
      return
    }
    // ArkTS requires receiver. An empty value omits the recipient list, as on iOS.
    this.runGiftRequest((store: GiftStore) => store.sendGift(giftID, 1, ''), () => {
      this.message = tr($r('app.string.gift_sent'), gift.name)
    })
  }

  private async runGiftRequest(request: (store: GiftStore) => Promise<void>, success: () => void): Promise<void> {
    if (!this.store || !this.room.available || this.busy) {
      return
    }
    this.busy = true
    this.message = ''
    this.error = ''
    try {
      await request(this.store)
      if (this.store) {
        success()
      }
    } catch (err) {
      if (this.store) {
        this.error = failure(err as Error)
      }
    }
    if (this.store) {
      this.busy = false
    }
  }

  private stopObservingGifts(): void {
    this.unsubscribe?.()
    this.unsubscribe = undefined
    this.store = undefined
    this.state = new GiftState()
  }

  build() {
    Column({ space: 8 }) {
      if (!this.host) {
        GiftMenu({ options: this.options, enabledForRoom: this.state.isGiftEnabled, busy: this.busy,
          loadFailed: !!this.error, send: (id: string) => this.sendGift(id), retry: () => this.refreshUsableGifts() })
          .enabled(this.room.available)
      }
      if (this.message) {
        Text(this.message).fontSize(16).textAlign(TextAlign.Center).id('gift.message')
      }
      ErrorText({ message: this.error })
    }.width('100%')
  }
}
