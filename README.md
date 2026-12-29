# AtomicXCore for HarmonyOS

English | [简体中文](README-ZH.md)

Build live streaming features in ArkTS with AtomicXCore. The [HarmonyOS example](example/README.md) covers 16 tasks, including starting a stream, joining as a guest, connecting hosts and monitoring live statistics.

## Add the SDK

Add these dependencies to `entry/oh-package.json5`. The versions below match the example.

```json5
{
  "dependencies": {
    "@tencentcloud/atomicxcore": "5.3.6",
    "@tencentcloud/liteavsdk_professional": "13.5.9128"
  }
}
```

Run `ohpm install --all` from your HarmonyOS project directory. To try the examples, open [example/](example/) in DevEco Studio and follow the [setup guide](example/README.md).

[TRTC documentation](https://trtc.io/document)
