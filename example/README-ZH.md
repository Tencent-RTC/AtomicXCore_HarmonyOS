# AtomicXCore API Examples · HarmonyOS

[English](README.md) | 简体中文

示例使用 ArkTS、ArkUI 和 Stage 模型，兼容 HarmonyOS 6.0.0（API 20）及以上版本，目标版本为 API 24。

## 运行示例

1. 安装 DevEco Studio 和 HarmonyOS 6.1.1（API 24）SDK。打开 `example/` 目录并同步依赖，或在该目录执行 `ohpm install --all`。
2. 在 [TRTC 控制台](https://console.trtc.io/app) 创建应用并开通直播服务。
3. 在 [GenerateTestUserSig.ets](entry/src/main/ets/debug/GenerateTestUserSig.ets) 中填写 `SDKAPPID` 和 `SECRETKEY`。默认空配置无法登录。
4. 使用真机时，在 [AppScope/app.json5](AppScope/app.json5) 设置自己的包名，并在 DevEco Studio 中为 default 产品配置调试签名。运行 `entry` 模块，输入用户 ID 登录，并按提示补全资料。

> 请勿提交凭证、证书或个人签名配置。本地生成 [UserSig](https://trtc.io/document/35166) 仅用于测试，正式业务请从服务端获取 UserSig。

## 体验直播

在两台设备上使用同一应用下的不同用户 ID 登录。第一台打开「主播开播」，允许使用摄像头和麦克风后开播。第二台打开「观看直播」，输入相同的房间 ID。体验连麦时，两端分别打开「主播连麦管理」和「观众连麦」。

## 基础示例

- [主播开播](entry/src/main/ets/basic/startlive/StartLivePage.ets)
- [获取直播列表](entry/src/main/ets/basic/livelist/LiveListPage.ets)
- [观看直播](entry/src/main/ets/basic/watchlive/WatchLivePage.ets)
- [主播连麦管理](entry/src/main/ets/basic/coguesthost/HostCoGuestManagementPanel.ets)
- [观众连麦](entry/src/main/ets/basic/coguestaudience/AudienceCoGuestPage.ets)

## 进阶示例

- [主播连线](entry/src/main/ets/advanced/cohost/CoHostPanel.ets)
- [主播 PK](entry/src/main/ets/advanced/pk/BattlePanel.ets)
- [音视频设备控制](entry/src/main/ets/advanced/devicecontrol/DeviceControlPage.ets)
- [基础美颜](entry/src/main/ets/advanced/basicbeauty/BasicBeautyPage.ets)
- [音效与耳返](entry/src/main/ets/advanced/audioeffect/AudioEffectPage.ets)
- [背景音乐](entry/src/main/ets/advanced/backgroundmusic/BackgroundMusicPage.ets)
- [评论收发](entry/src/main/ets/advanced/barrage/BarragePanel.ets)
- [点赞](entry/src/main/ets/advanced/like/LikePanel.ets)
- [礼物收发](entry/src/main/ets/advanced/gift/GiftPage.ets)
- [观众管理](entry/src/main/ets/advanced/audiencemanagement/AudienceManagementPanel.ets)
- [直播状态与统计](entry/src/main/ets/advanced/livestatistics/LiveStatisticsPanel.ets)

[ExampleCatalog.ets](entry/src/main/ets/app/examplelist/ExampleCatalog.ets) 登记示例入口。 [ExamplePage.ets](entry/src/main/ets/app/ExamplePage.ets) 将各入口映射到对应页面或面板。

## 本地检查

将 Node.js、ohpm 和 hvigorw 加入 PATH 后，在仓库根目录执行以下命令，检查本地化资源并运行 Hypium 单元测试。

```sh
cd example
bash tools/run_tests.sh
```
