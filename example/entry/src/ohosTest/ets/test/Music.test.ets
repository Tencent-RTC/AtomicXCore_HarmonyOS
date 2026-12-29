import { application } from '@kit.AbilityKit'
import { fileIo } from '@kit.CoreFileKit'
import { abilityDelegatorRegistry } from '@kit.TestKit'
import { describe, expect, it } from '@ohos/hypium'
import { AudioMusicParam, MusicState } from '@tencentcloud/atomicxcore'
import { copyTrack, tracks } from '../../../main/ets/common/media/DemoTracks'
import { musicTime } from '../../../main/ets/common/ui/MusicTimeline'

export default function musicTests(): void {
  describe('MusicBoundaries', () => {
    it('copiesAllWavFilesToAbsoluteSandboxPaths', 0, async () => {
      const app = abilityDelegatorRegistry.getAbilityDelegator().getAppContext()
      const context = await application.createModuleContext(app.getApplicationContext(), 'entry')
      for (let i = 0; i < tracks.length; i++) {
        const path = await copyTrack(context, tracks[i], i)
        expect(path.startsWith(context.cacheDir + '/')).assertTrue()
        expect(fileIo.statSync(path).size > 44).assertTrue()
        const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY)
        try {
          const header = new ArrayBuffer(12)
          expect(fileIo.readSync(file.fd, header)).assertEqual(12)
          const data = new Uint8Array(header)
          expect(data[0] === 82 && data[1] === 73 && data[8] === 87 && data[11] === 69).assertTrue()
        } finally {
          fileIo.closeSync(file)
        }
      }
      expect(musicTime(62500)).assertEqual('01:02')
    })

    it('usesSinglePlayAndSdkVolumeDefaults', 0, () => {
      expect(new AudioMusicParam().loopCount).assertEqual(0)
      expect(new MusicState().musicVolume).assertEqual(60)
      expect(musicTime(0)).assertEqual('00:00')
      expect(musicTime(59999)).assertEqual('00:59')
    })
  })
}
