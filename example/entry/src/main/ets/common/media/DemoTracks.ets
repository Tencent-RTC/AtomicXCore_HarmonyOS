import { common } from '@kit.AbilityKit'
import { fileIo } from '@kit.CoreFileKit'
import { tr } from '../Localization'

export interface DemoTrack {
  name: string
  title: Resource
}

export const tracks: DemoTrack[] = [
  { name: 'demo_bright.wav', title: $r('app.string.background_music_bright') },
  { name: 'demo_afternoon.wav', title: $r('app.string.background_music_afternoon') },
  { name: 'demo_quiet.wav', title: $r('app.string.background_music_quiet') }
]

// MusicStore takes a full sandbox path, not a rawfile resource ID. Replace the complete
// file atomically so that a new session never truncates a file still open in the old one.
export async function copyTrack(context: common.Context, track: DemoTrack, id: number): Promise<string> {
  const path = context.cacheDir + '/' + track.name
  const staging = path + '.' + id.toString() + '.part'
  try {
    const data = await context.resourceManager.getRawFileContent('audio/' + track.name)
    const file = await fileIo.open(staging, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
    try {
      const buffer = data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength)
      if (!data.length || (await fileIo.write(file.fd, buffer)) !== data.byteLength) {
        throw new Error(tr($r('app.string.background_music_missing_file')))
      }
    } finally {
      await fileIo.close(file)
    }
    await fileIo.rename(staging, path)
  } catch (err) {
    await fileIo.unlink(staging).catch(() => {})
    throw err as Error
  }
  return path
}
