import { AppCoordinator } from '../app/AppCoordinator'

@Entry
@Component
struct Index {
  build() {
    Stack() {
      AppCoordinator()
    }.width('100%').height('100%')
  }
}
