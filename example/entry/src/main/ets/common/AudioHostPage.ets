import { ExampleRoute } from '../app/ExampleRoute'
import { StartLivePage } from '../basic/startlive/StartLivePage'
import { AudioEnvironment } from './AudioEnvironment'
import { LiveRoom } from './LiveRoom'

@Component
export struct AudioHostPage {
  @Require route: ExampleRoute
  @BuilderParam feature: (room: LiveRoom) => void
  @Provide('audioEnvironment') environment: AudioEnvironment = new AudioEnvironment()

  aboutToAppear(): void {
    this.environment.start()
  }

  aboutToDisappear(): void {
    this.environment.stop()
  }

  build() {
    StartLivePage({ route: this.route, showRoomID: false,
      feature: (room: LiveRoom) => { this.feature(room) } })
  }
}
