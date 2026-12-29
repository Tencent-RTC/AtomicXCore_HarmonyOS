import { BasicData, BasicDataSource } from '@tencentcloud/atomicxcore'

// Both generations of DataChangeListener occur in third-party IDataSource implementations.
// Re-read the SDK snapshot instead of appending a second copy of a delta.
export class ExampleDataObserver implements DataChangeListener {
  private changed: () => void

  constructor(changed: () => void) {
    this.changed = changed
  }

  static observe<T extends BasicData>(source: BasicDataSource<T>, changed: () => void): () => void {
    const listener = new ExampleDataObserver(changed)
    source.registerDataChangeListener(listener)
    let active = true
    return () => {
      if (active) {
        active = false
        listener.changed = () => {}
        source.unregisterDataChangeListener(listener)
      }
    }
  }

  onDataReloaded(): void { this.changed() }
  onDataAdded(index: number): void { this.changed() }
  onDataAdd(index: number): void { this.changed() }
  onDataMoved(from: number, to: number): void { this.changed() }
  onDataMove(from: number, to: number): void { this.changed() }
  onDataDeleted(index: number): void { this.changed() }
  onDataDelete(index: number): void { this.changed() }
  onDataChanged(index: number): void { this.changed() }
  onDataChange(index: number): void { this.changed() }
  onDatasetChange(operations: DataOperation[]): void { this.changed() }
}
