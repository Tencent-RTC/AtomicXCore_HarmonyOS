import { util } from '@kit.ArkTS'
import { zlib } from '@kit.BasicServicesKit'
import { cryptoFramework } from '@kit.CryptoArchitectureKit'

// For local testing only. In production, request a UserSig from your server.
export class GenerateTestUserSig {
  static readonly SDKAPPID: number = 0
  private static readonly SECRETKEY: string = ''

  static get isConfigured(): boolean {
    return GenerateTestUserSig.SDKAPPID > 0 && GenerateTestUserSig.SECRETKEY.trim().length > 0
  }

  static async genTestUserSig(userId: string): Promise<string> {
    if (!GenerateTestUserSig.isConfigured || !userId.trim()) {
      return ''
    }
    return GenerateTestUserSig.genTLSSignature(userId, GenerateTestUserSig.SDKAPPID, GenerateTestUserSig.SECRETKEY)
  }

  static async genTLSSignature(userId: string, sdkAppId: number, secret: string): Promise<string> {
    const now = Math.floor(Date.now() / 1000)
    const expiry = 604800
    const content = 'TLS.identifier:' + userId + '\nTLS.sdkappid:' + sdkAppId +
      '\nTLS.time:' + now + '\nTLS.expire:' + expiry + '\n'
    const encoder = new util.TextEncoder()
    const base64 = new util.Base64Helper()
    let key: cryptoFramework.SymKey | undefined = undefined
    try {
      const generator = cryptoFramework.createSymKeyGenerator('HMAC')
      key = await generator.convertKey({ data: encoder.encodeInto(secret) })
      const mac = cryptoFramework.createMac('SHA256')
      await mac.init(key)
      await mac.update({ data: encoder.encodeInto(content) })
      const signature = await mac.doFinal()
      const payload: Record<string, string | number> = {
        'TLS.ver': '2.0',
        'TLS.identifier': userId,
        'TLS.sdkappid': sdkAppId,
        'TLS.time': now,
        'TLS.expire': expiry,
        'TLS.sig': base64.encodeToStringSync(signature.data)
      }
      const data = encoder.encodeInto(JSON.stringify(payload))
      const zip = zlib.createZipSync()
      const buffer = new ArrayBuffer(await zip.compressBound(data.byteLength))
      const result = await zip.compress(buffer, data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength))
      if (result.status !== zlib.ReturnStatus.OK) {
        return ''
      }
      return base64.encodeToStringSync(new Uint8Array(buffer, 0, result.destLen))
        .replace(/\+/g, '*').replace(/\//g, '-').replace(/=/g, '_')
    } catch {
      return ''
    } finally {
      key?.clearMem()
    }
  }
}
