# AtomicXCore for HarmonyOS

[English](README.md) | 简体中文

使用 AtomicXCore 在 ArkTS 应用中接入直播功能。[鸿蒙示例工程](example/README-ZH.md) 包含 16 个示例，涵盖主播开播、观众连麦、主播连线和直播统计等功能。

## 接入 SDK

在 `entry/oh-package.json5` 中添加以下依赖。版本与示例工程一致。

```json5
{
  "dependencies": {
    "@tencentcloud/atomicxcore": "5.3.6",
    "@tencentcloud/liteavsdk_professional": "13.5.9128"
  }
}
```

在鸿蒙工程目录执行 `ohpm install --all`。体验示例时，使用 DevEco Studio 打开 [example/](example/)，按[运行指南](example/README-ZH.md)配置并运行。

[TRTC 官方文档](https://trtc.io/document)
