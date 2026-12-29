import sdkBoundaryTests from './SdkBoundary.test'
import musicTests from './Music.test'

export default function testsuite(): void {
  sdkBoundaryTests()
  musicTests()
}
