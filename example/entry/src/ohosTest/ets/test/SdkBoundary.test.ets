import { application } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { zlib } from '@kit.BasicServicesKit'
import { abilityDelegatorRegistry } from '@kit.TestKit'
import { describe, expect, it } from '@ohos/hypium'
import { BasicDataSource, DeviceInfo, DeviceState, DeviceStatus, ErrorInfo, Role, PusherInfo, CoGuestLayoutTemplate,
  LiveInfo, LiveUserInfo, SeatUserInfo } from '@tencentcloud/atomicxcore'
import { advancedExamples, basicExamples, ExampleID, examples } from '../../../main/ets/app/examplelist/ExampleCatalog'
import { ExampleRoute } from '../../../main/ets/app/ExampleRoute'
import { ExampleDataObserver } from '../../../main/ets/common/ExampleDataObserver'
import { LiveRoom } from '../../../main/ets/common/LiveRoom'
import { isValidCommentLength } from '../../../main/ets/advanced/barrage/BarragePanel'
import { connectedGuests, currentLayout, pendingApplicants } from '../../../main/ets/basic/coguesthost/HostCoGuestManagementPanel'
import { otherCamera } from '../../../main/ets/common/CaptureSession'
import { hostLiveID, liveIDError } from '../../../main/ets/common/LiveID'
import { failure, setResources } from '../../../main/ets/common/Localization'
import { GenerateTestUserSig } from '../../../main/ets/debug/GenerateTestUserSig'

function user(id: string): LiveUserInfo {
  const value = new LiveUserInfo()
  value.userID = id
  return value
}

function seat(id: string, room: string): SeatUserInfo {
  const value = new SeatUserInfo()
  value.userID = id
  value.liveID = room
  return value
}

export default function sdkBoundaryTests(): void {
  describe('SdkBoundaries', () => {
    it('observesSdkSnapshotsAndUnregistersOnce', 0, () => {
      const source = new BasicDataSource<LiveUserInfo>()
      let changes = 0
      let size = 0
      const detach = ExampleDataObserver.observe(source, () => {
        changes++
        size = source.getAllData().length
      })
      source.setData([user('first'), user('second')])
      expect(size).assertEqual(2)
      source.deleteDataByIndex(0)
      expect(size).assertEqual(1)
      const previous = changes
      source.notifyDataChange(0)
      expect(changes > previous).assertTrue()
      const last = changes
      detach()
      detach()
      source.notifyDataReload()
      expect(changes).assertEqual(last)
    })

    it('invalidatesThePanelBeforePoppingAndStopsOnce', 0, () => {
      const room = new LiveRoom('live', 'me')
      let order = ''
      const visit = new ExampleRoute(ExampleID.watchLive, 'me', () => order += 'pop')
      visit.onBack = () => visit.close()
      visit.onInvalidate = () => {
        expect(visit.active).assertFalse()
        room.stop()
      }
      room.connected = true
      expect(room.available).assertTrue()
      room.foreground = false
      expect(room.available).assertFalse()
      room.foreground = true
      room.onStop = () => {
        expect(room.available).assertFalse()
        order += 'stop'
      }
      room.onPushStopped = () => order += 'stale'
      visit.back()
      visit.close()
      room.stop()
      expect(room.onStop === undefined).assertTrue()
      expect(room.onPushStopped === undefined).assertTrue()
      expect(order).assertEqual('stoppop')
    })

    it('accountInvalidationNeverPopsANewPage', 0, () => {
      const ids = examples.map((item) => item.id)
      expect(basicExamples.length).assertEqual(5)
      expect(advancedExamples.length).assertEqual(11)
      expect(ids.join(',')).assertEqual('pusher,list,player,seats,apply,coHost,battle,devices,beauty,effects,music,comments,likes,gifts,audience,statistics')
      expect(ids.length).assertEqual(16)
      expect(new Set(ids).size).assertEqual(16)
      let order = ''
      const visit = new ExampleRoute(ExampleID.startLive, 'me', () => order += 'pop')
      visit.onInvalidate = () => order += 'stop'
      visit.invalidate()
      visit.back()
      visit.close()
      expect(order).assertEqual('stop')
    })

    it('countsGraphemesAtTheCommentLimit', 0, () => {
      expect(isValidCommentLength('')).assertFalse()
      expect(isValidCommentLength('a'.repeat(200))).assertTrue()
      expect(isValidCommentLength('a'.repeat(201))).assertFalse()
      expect(isValidCommentLength('e\u0301'.repeat(200))).assertTrue()
      expect(isValidCommentLength('👩🏽‍💻'.repeat(200))).assertTrue()
      expect(isValidCommentLength('👩🏽‍💻'.repeat(201))).assertFalse()
    })

    it('filtersHostDuplicatesAndCurrentMembers', 0, () => {
      const connected = [seat('owner', 'live'), seat('member', 'live'), seat('member', 'live'),
        seat('other', 'unrelated'), seat('  ', 'live')]
      const requests = [user('member'), user('owner'), user('applicant'), user('applicant'), user('other'), user(' ')]
      const owner = seat('otherOwner', 'live')
      owner.role = Role.OWNER
      connected.push(owner)
      const members = connectedGuests(connected, 'live', 'owner')
      const rows = pendingApplicants(requests, members, 'owner', new Set<string>())
      expect(members.length).assertEqual(1)
      const resolved = new Set<string>(['applicant'])
      expect(pendingApplicants(requests, members, 'owner', resolved).length).assertEqual(1)
      expect(rows.length).assertEqual(2)
      expect(rows[0].userID).assertEqual('applicant')
      expect(rows[1].userID).assertEqual('other')
    })

    it('generatesSafeHostIDsAndUsesThePublishedDefault', 0, () => {
      const id = 'a'.repeat(43)
      expect(hostLiveID(id)).assertEqual('live_' + id)
      expect(hostLiveID(id + 'x').length).assertEqual(41)
      expect(hostLiveID('a?b').includes('?')).assertFalse()
      expect(hostLiveID('😀'.repeat(11)).length).assertEqual(41)
      expect(new PusherInfo().isPublicVisible).assertTrue()
    })

    it('validatesInputInBytesAndPreservesSdkErrors', 0, async () => {
      const app = abilityDelegatorRegistry.getAbilityDelegator().getAppContext()
      // $r in this test bundle resolves against entry_test's generated resource IDs.
      const context = await application.createModuleContext(app.getApplicationContext(), 'entry_test')
      setResources(context.resourceManager)
      try {
        const full = '😀'.repeat(12)
        expect(liveIDError(full)).assertEqual('')
        expect(liveIDError(full + 'x').includes('48')).assertTrue()
        expect(liveIDError('').includes('48')).assertTrue()
        expect(liveIDError('a?b').length > 0).assertTrue()
        const message = 'Example detail %1$s'
        const formatted = failure(new ErrorInfo(-42, message) as Error)
        expect(formatted.includes('-42') && formatted.includes(message)).assertTrue()
      } finally {
        setResources(undefined)
      }
    })

    it('switchesOnlyFromAnActiveCameraToADistinctSdkDevice', 0, () => {
      const state = new DeviceState()
      const front = new DeviceInfo()
      front.deviceId = 'front'
      const rear = new DeviceInfo()
      rear.deviceId = 'rear'
      state.cameraList = [new DeviceInfo(), front, rear]
      expect(otherCamera(state) === undefined).assertTrue()
      state.cameraStatus = DeviceStatus.on
      expect(otherCamera(state) === undefined).assertTrue()
      state.currentCamera = front
      expect(otherCamera(state)?.deviceId).assertEqual('rear')
      state.cameraList = [front]
      expect(otherCamera(state) === undefined).assertTrue()
    })

    it('prefersThisRoomOverAConfirmedLayoutAndIgnoresOtherRooms', 0, () => {
      const info = new LiveInfo()
      info.liveID = 'live'
      info.seatLayoutTemplateID = new CoGuestLayoutTemplate(CoGuestLayoutTemplate.dynamicLayout.templateId).templateId
      const confirmed = CoGuestLayoutTemplate.floatLayout.templateId
      expect(currentLayout(info, 'other') === undefined).assertTrue()
      expect(currentLayout(info, 'other', confirmed)?.capacity).assertEqual(6)
      expect(currentLayout(info, 'live', confirmed)?.capacity).assertEqual(8)
      expect(currentLayout(new LiveInfo(), 'live', confirmed)?.capacity).assertEqual(6)
      info.seatLayoutTemplateID = CoGuestLayoutTemplate.floatLayout.templateId
      expect(currentLayout(info, 'live')?.capacity).assertEqual(6)
      info.seatLayoutTemplateID = CoGuestLayoutTemplate.gridLayout.templateId
      expect(currentLayout(info, 'live')?.capacity).assertEqual(8)
      info.seatLayoutTemplateID = CoGuestLayoutTemplate.columnLayout.templateId
      expect(currentLayout(info, 'live')?.capacity).assertEqual(6)
      info.seatLayoutTemplateID = -1
      expect(currentLayout(info, 'live', confirmed) === undefined).assertTrue()
    })

    it('encodesAndInflatesDisposableTestSignature', 0, async () => {
      // Generate a fresh disposable input in memory. No configuration, logging or login.
      const input = util.generateRandomUUID(true).replace(/-/g, '')
      const encoded = await GenerateTestUserSig.genTLSSignature('offline', 1, input)
      const content = new util.Base64Helper().decodeSync(encoded.replace(/\*/g, '+').replace(/-/g, '/').replace(/_/g, '='))
      const buffer = new ArrayBuffer(1024)
      const result = await zlib.createZipSync().uncompress(buffer,
        content.buffer.slice(content.byteOffset, content.byteOffset + content.byteLength))
      expect(result.status === zlib.ReturnStatus.OK).assertTrue()
      const json = util.TextDecoder.create().decodeToString(new Uint8Array(buffer, 0, result.destLen))
      const doc = JSON.parse(json) as Record<string, string | number>
      expect(doc['TLS.identifier'] === 'offline' && doc['TLS.sdkappid'] === 1).assertTrue()
      expect(doc['TLS.ver'] === '2.0' && doc['TLS.expire'] === 604800).assertTrue()
      expect(new util.Base64Helper().decodeSync(doc['TLS.sig'] as string).length === 32).assertTrue()
    })
  })
}
