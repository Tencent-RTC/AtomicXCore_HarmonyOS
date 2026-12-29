import { ExampleRoute } from './ExampleRoute'
import { ExampleID } from './examplelist/ExampleCatalog'
import { AudioHostPage } from '../common/AudioHostPage'
import { LiveChannelPage } from '../common/LiveChannelPage'
import { LiveRoom } from '../common/LiveRoom'
import { StartLivePage } from '../basic/startlive/StartLivePage'
import { LiveListPage } from '../basic/livelist/LiveListPage'
import { WatchLivePage } from '../basic/watchlive/WatchLivePage'
import { AudienceCoGuestPage } from '../basic/coguestaudience/AudienceCoGuestPage'
import { HostCoGuestManagementPanel } from '../basic/coguesthost/HostCoGuestManagementPanel'
import { CoHostPanel, HostLink } from '../advanced/cohost/CoHostPanel'
import { BattlePanel } from '../advanced/pk/BattlePanel'
import { DeviceControlPage } from '../advanced/devicecontrol/DeviceControlPage'
import { BasicBeautyPage } from '../advanced/basicbeauty/BasicBeautyPage'
import { AudioEffectPage } from '../advanced/audioeffect/AudioEffectPage'
import { BackgroundMusicPage } from '../advanced/backgroundmusic/BackgroundMusicPage'
import { BarragePanel } from '../advanced/barrage/BarragePanel'
import { LikePanel } from '../advanced/like/LikePanel'
import { GiftPage } from '../advanced/gift/GiftPage'
import { AudienceManagementPanel } from '../advanced/audiencemanagement/AudienceManagementPanel'
import { LiveStatisticsPanel } from '../advanced/livestatistics/LiveStatisticsPanel'

@Component
export struct ExamplePage {
  @Require visit: ExampleRoute

  @Builder
  private hostCoGuestManagementPanel(room: LiveRoom) {
    HostCoGuestManagementPanel({ room: room })
  }

  @Builder
  private coHostPanel(room: LiveRoom) {
    CoHostPanel({ room: room })
  }

  @Builder
  private battlePanel(room: LiveRoom) {
    CoHostPanel({ room: room, connectedControls: this.battleControls })
  }

  @Builder
  private battleControls(room: LiveRoom, link: HostLink) {
    BattlePanel({ room: room, link: link })
  }

  @Builder
  private audioEffectPanel(room: LiveRoom) {
    AudioEffectPage({ room: room })
  }

  @Builder
  private backgroundMusicPanel(room: LiveRoom) {
    BackgroundMusicPage({ room: room })
  }

  @Builder
  private barragePanel(room: LiveRoom) {
    BarragePanel({ room: room })
  }

  @Builder
  private likePanel(room: LiveRoom) {
    LikePanel({ room: room })
  }

  @Builder
  private audienceManagementPanel(room: LiveRoom) {
    AudienceManagementPanel({ room: room })
  }

  @Builder
  private liveStatisticsPanel(room: LiveRoom) {
    LiveStatisticsPanel({ room: room })
  }

  build() {
    if (this.visit.id === ExampleID.startLive) {
      StartLivePage({ route: this.visit })
    } else if (this.visit.id === ExampleID.liveList) {
      LiveListPage({ route: this.visit })
    } else if (this.visit.id === ExampleID.watchLive) {
      WatchLivePage({ route: this.visit })
    } else if (this.visit.id === ExampleID.coGuestAudience) {
      AudienceCoGuestPage({ route: this.visit })
    } else if (this.visit.id === ExampleID.coGuestHost) {
      StartLivePage({ route: this.visit, feature: this.hostCoGuestManagementPanel })
    } else if (this.visit.id === ExampleID.coHost) {
      StartLivePage({ route: this.visit, feature: this.coHostPanel })
    } else if (this.visit.id === ExampleID.pk) {
      StartLivePage({ route: this.visit, feature: (room: LiveRoom) => { this.battlePanel(room) } })
    } else if (this.visit.id === ExampleID.deviceControl) {
      DeviceControlPage({ route: this.visit })
    } else if (this.visit.id === ExampleID.basicBeauty) {
      BasicBeautyPage({ route: this.visit })
    } else if (this.visit.id === ExampleID.audioEffect) {
      AudioHostPage({ route: this.visit, feature: this.audioEffectPanel })
    } else if (this.visit.id === ExampleID.backgroundMusic) {
      AudioHostPage({ route: this.visit, feature: this.backgroundMusicPanel })
    } else if (this.visit.id === ExampleID.barrage) {
      LiveChannelPage({ route: this.visit, feature: this.barragePanel, fillRoom: true })
    } else if (this.visit.id === ExampleID.like) {
      LiveChannelPage({ route: this.visit, feature: this.likePanel })
    } else if (this.visit.id === ExampleID.gift) {
      GiftPage({ route: this.visit })
    } else if (this.visit.id === ExampleID.audienceManagement) {
      StartLivePage({ route: this.visit, feature: this.audienceManagementPanel })
    } else if (this.visit.id === ExampleID.liveStatistics) {
      StartLivePage({ route: this.visit, feature: this.liveStatisticsPanel })
    }
  }
}
