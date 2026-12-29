# AtomicXCore API Examples · HarmonyOS

English | [简体中文](README-ZH.md)

This ArkTS and ArkUI app uses the Stage model. It supports HarmonyOS 6.0.0 (API 20) and later and targets API 24.

## Run the app

1. Install DevEco Studio with the HarmonyOS 6.1.1 (API 24) SDK. Open the `example/` directory and sync dependencies, or run `ohpm install --all` in that directory.
2. Create an application and enable live streaming in the [TRTC console](https://console.trtc.io/app).
3. Set `SDKAPPID` and `SECRETKEY` in [GenerateTestUserSig.ets](entry/src/main/ets/debug/GenerateTestUserSig.ets). The default values disable sign-in.
4. For a physical device, set a bundle name you control in [AppScope/app.json5](AppScope/app.json5) and configure debug signing for the default product in DevEco Studio. Run the `entry` module, enter a user ID and complete your profile when prompted.

> Keep credentials, certificates and personal signing settings out of version control. Local [UserSig generation](https://trtc.io/document/35166) is for testing only. In production, request a UserSig from your server.

## Try a live stream

Sign in on two devices using different user IDs in the same application. On the first device, open **Go Live**, allow camera and microphone access and start streaming. On the second device, open **Watch Live** and enter the same room ID. For co-guest requests, open **Host Co-Guest Management** and **Audience Co-Guest** on the respective devices.

## Basics

- [Go Live](entry/src/main/ets/basic/startlive/StartLivePage.ets)
- [Live Stream List](entry/src/main/ets/basic/livelist/LiveListPage.ets)
- [Watch Live](entry/src/main/ets/basic/watchlive/WatchLivePage.ets)
- [Host Co-Guest Management](entry/src/main/ets/basic/coguesthost/HostCoGuestManagementPanel.ets)
- [Audience Co-Guest](entry/src/main/ets/basic/coguestaudience/AudienceCoGuestPage.ets)

## Advanced

- [Host Connection](entry/src/main/ets/advanced/cohost/CoHostPanel.ets)
- [Host PK](entry/src/main/ets/advanced/pk/BattlePanel.ets)
- [Audio & Video Devices](entry/src/main/ets/advanced/devicecontrol/DeviceControlPage.ets)
- [Basic Beauty Effects](entry/src/main/ets/advanced/basicbeauty/BasicBeautyPage.ets)
- [Audio Effects & Monitoring](entry/src/main/ets/advanced/audioeffect/AudioEffectPage.ets)
- [Background Music](entry/src/main/ets/advanced/backgroundmusic/BackgroundMusicPage.ets)
- [Live Comments](entry/src/main/ets/advanced/barrage/BarragePanel.ets)
- [Likes](entry/src/main/ets/advanced/like/LikePanel.ets)
- [Live Gifts](entry/src/main/ets/advanced/gift/GiftPage.ets)
- [Audience Management](entry/src/main/ets/advanced/audiencemanagement/AudienceManagementPanel.ets)
- [Live Status & Statistics](entry/src/main/ets/advanced/livestatistics/LiveStatisticsPanel.ets)

[ExampleCatalog.ets](entry/src/main/ets/app/examplelist/ExampleCatalog.ets) lists the features. [ExamplePage.ets](entry/src/main/ets/app/ExamplePage.ets) routes each entry to its page or panel.

## Local checks

With Node.js, ohpm and hvigorw on your PATH, run the following from the repository root to check localized resources and run Hypium unit tests.

```sh
cd example
bash tools/run_tests.sh
```
