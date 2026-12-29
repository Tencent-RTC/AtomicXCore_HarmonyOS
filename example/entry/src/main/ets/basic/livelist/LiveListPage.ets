import { LiveInfo, LiveListStore } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../../app/ExampleRoute'
import { LiveListView, StreamRow } from '../../common/ui/LiveListView'
import { PageHeader } from '../../common/ui/PageHeader'
import { failure } from '../../common/Localization'

@Component
export struct LiveListPage {
  @Require route: ExampleRoute
  @State private cursor: string = ''
  private lastVisible: number = -1
  @State private loading: boolean = false
  @State private refreshing: boolean = false
  @State private error: string = ''
  @State private rows: StreamRow[] = []

  aboutToAppear(): void {
    this.fetchLiveList('')
  }

  private loadMoreIfNeeded(): void {
    if (this.cursor && !this.error && this.lastVisible >= this.rows.length - 2) {
      this.fetchLiveList(this.cursor)
    }
  }

  private async fetchLiveList(cursor: string): Promise<void> {
    if (!this.route.active || this.loading) {
      return
    }
    if (!cursor) {
      this.lastVisible = -1
    }
    this.loading = true
    this.error = ''
    const store = LiveListStore.shared()
    try {
      await store.fetchLiveList(cursor, 20)
      if (!this.route.active) {
        return
      }
      const state = store.liveState
      this.rows = state.liveList.getAllData().map((room: LiveInfo) =>
        new StreamRow(room.liveID, room.liveName, room.liveOwner.userName || room.liveOwner.userID))
      const next = state.liveListCursor
      this.cursor = next === cursor ? '' : next
    } catch (err) {
      if (this.route.active) {
        this.error = failure(err as Error, $r('app.string.live_list_fetch_failed'))
        this.cursor = cursor
      }
    } finally {
      if (this.route.active) {
        this.loading = false
        this.refreshing = false
        this.loadMoreIfNeeded()
      }
    }
  }

  build() {
    Column() {
      PageHeader({ title: $r('app.string.home_live_list_title'), back: () => this.route.close(),
        trailing: $r('app.string.common_refresh'), trailingID: 'liveList.refresh',
        trailingAvailable: !this.loading, more: () => this.fetchLiveList('') })
      LiveListView({ rows: this.rows, loading: this.loading, error: this.error, hasMore: !!this.cursor,
        refreshing: $refreshing, refresh: () => this.fetchLiveList(''), retry: () => this.fetchLiveList(this.cursor),
        reportLastVisibleRow: (index: number) => {
          this.lastVisible = index
          this.loadMoreIfNeeded()
        } }).layoutWeight(1).width('100%')
    }.width('100%').height('100%').backgroundColor($r('app.color.background'))
  }
}
