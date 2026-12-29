import { ExampleID } from './examplelist/ExampleCatalog'

// One route per visit. System back and the navigation button use the same page callback.
export class ExampleRoute {
  readonly id: ExampleID
  readonly userID: string
  private pop: () => void
  onBack?: () => void
  // Called once on close, NavDestination removal, account loss or window destruction.
  onInvalidate?: () => void
  active: boolean = true

  constructor(id: ExampleID, userID: string, pop: () => void) {
    this.id = id
    this.userID = userID
    this.pop = pop
  }

  back(): void {
    if (this.onBack) {
      this.onBack()
    } else {
      this.close()
    }
  }

  close(): void {
    if (this.active) {
      this.invalidate()
      this.pop()
    }
  }

  invalidate(): void {
    if (!this.active) {
      return
    }
    this.active = false
    this.onInvalidate?.()
    this.onBack = undefined
    this.onInvalidate = undefined
  }
}
