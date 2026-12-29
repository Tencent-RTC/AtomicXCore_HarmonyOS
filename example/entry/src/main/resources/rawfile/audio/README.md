# 示例音乐

沿用 iOS 工程自行合成的三段单声道 22,050 Hz、16-bit PCM WAV，没有使用外部歌曲或录音。
从仓库根目录执行 `python3 live/iOS/Tools/generate_demo_music.py` 后，可从
`live/iOS/AtomicAPIExample/Resources/Audio/` 同步三份音频。详见该目录的 README。

HarmonyOS 运行时按需复制到应用沙箱，向 MusicStore 提供完整文件路径。
