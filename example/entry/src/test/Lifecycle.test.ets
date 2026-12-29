import { describe, expect, it } from '@ohos/hypium'
import { AccountPage, destination, validNickname, validUserID } from '../main/ets/app/login/LoginState'
import { metric } from '../main/ets/common/LiveMetrics'
import { CaptureKind, ExampleDeviceOwnership } from '../main/ets/common/ExampleDeviceOwnership'

export default function lifecycleTest(): void {
  describe('LiveLifecycle', () => {
    it('waitsForMatchingProfile', 0, () => {
      expect(validUserID('')).assertFalse()
      expect(validUserID(' a ')).assertFalse()
      expect(validUserID('guest_1')).assertTrue()
      expect(destination('a', false, 'a', 'A', 'url')).assertEqual(AccountPage.login)
      expect(destination('a', true, 'b', 'B', 'url')).assertEqual(AccountPage.login)
      expect(destination('a', true, 'a', ' ', 'url')).assertEqual(AccountPage.profile)
      expect(destination('a', true, 'a', 'A', '\n')).assertEqual(AccountPage.profile)
      expect(destination('a', true, 'a', 'A', 'url')).assertEqual(AccountPage.home)
    })

    it('rejectsControlCharactersAndEmptyNames', 0, () => {
      expect(validUserID('A B')).assertFalse()
      expect(validUserID('test\u0000')).assertFalse()
      expect(validNickname(' ')).assertFalse()
      expect(validNickname('a\nb')).assertFalse()
      expect(validNickname('a\u2028b')).assertFalse()
      expect(validNickname('Ada Example')).assertTrue()
    })

    it('usesOnlyTheMatchingLoginSnapshot', 0, () => {
      expect(destination('', true, '', 'A', 'url')).assertEqual(AccountPage.login)
      expect(destination('abc', true, undefined)).assertEqual(AccountPage.login)
      expect(destination('abc', true, 'abc')).assertEqual(AccountPage.profile)
      expect(destination('abc', true, 'abc', ' A ', ' url ')).assertEqual(AccountPage.home)
    })

    it('preservesZeroAndMissingSamples', 0, () => {
      expect(metric()).assertEqual('—')
      expect(metric(Number.NaN)).assertEqual('—')
      expect(metric(0)).assertEqual('0')
      expect(metric(24)).assertEqual('24')
    })

    it('deferredDeviceCompletionFollowsTheLatestOwner', 0, () => {
      let event = ''
      const camera = CaptureKind.camera
      const previous = new ExampleDeviceOwnership(() => event += 'old')
      const current = new ExampleDeviceOwnership((kind: CaptureKind) =>
        event += kind === camera ? 'camera' : 'mic')
      previous.release()
      expect(current.current).assertTrue()
      current.begin(camera)
      ExampleDeviceOwnership.reconcile(camera, () => event += 'close')
      ExampleDeviceOwnership.reconcile(camera, () => event += 'close')
      expect(event).assertEqual('')
      ExampleDeviceOwnership.reconcile(CaptureKind.microphone, () => event += 'close')
      expect(event).assertEqual('mic')
      current.finish(camera)
      expect(event).assertEqual('miccamera')
      current.release()
      ExampleDeviceOwnership.reconcile(camera, () => event += 'close')
      expect(event).assertEqual('miccameraclose')
    })

    it('ownerChangeWhileDeferredCannotRestoreOldIntent', 0, () => {
      let restored = false
      const old = new ExampleDeviceOwnership(() => restored = true)
      old.begin(CaptureKind.camera)
      ExampleDeviceOwnership.reconcile(CaptureKind.camera, () => {})
      const current = new ExampleDeviceOwnership(() => {})
      old.finish(CaptureKind.camera)
      old.release()
      current.release()
      expect(restored).assertFalse()
    })

    it('closesUnownedDevicesOnlyOnce', 0, () => {
      let closes = 0
      const owner = new ExampleDeviceOwnership(() => {})
      owner.release()
      ExampleDeviceOwnership.reconcile(CaptureKind.camera, () => closes++)
      expect(closes).assertEqual(1)
    })
  })
}
