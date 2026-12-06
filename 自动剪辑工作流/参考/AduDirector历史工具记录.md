# AduDirector 历史工具记录

按需查阅，旧版试验记录如下。执行步骤以统一十步为准。



以下路径为本机参考，执行前检查文件是否存在；版本升级或更换电脑后重新定位。2026-11-28 已用 Codex 直接运行 FFmpeg 和 Whisper.cpp，从原视频生成中文 SRT 与 JSON 草稿；这只验证了本地转写，尚未验证导入无模板 AduDirector 工程或按词粗剪。

| 工具 | 本机位置 | 用途与状态 |
| --- | --- | --- |
| Whisper.cpp 程序 | `E:\自动剪辑\工具\whisper-cpp\Release\whisper-cli.exe` | 已实际运行，本地语音识别。 |
| Whisper 中文多语言 base 模型 | `E:\自动剪辑\工具\whisper-cpp\models\ggml-base.bin` | 已实际使用；识别可能有错字，不能省略校对。 |
| FFmpeg | `C:\Users\31831\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.1-full_build\bin\ffmpeg.exe` | 已实际使用，提取单声道 16 kHz PCM 音频；路径可能随更新变化，可用 `Get-Command ffmpeg` 查找。 |
| Video Use 技能 | `C:\Users\31831\.codex\skills\video-use\SKILL.md`；完整运行副本 `E:\自动剪辑\工具\video-use` | 本次只读作参考，未运行其 Scribe 脚本；不要求使用它运行 Whisper。 |
| Codex Agent | 当前 Codex 会话 | 组织工具运行并检查草稿；本次未使用子 Agent 或转写插件。 |

复用时先确认输入视频和输出目录，不覆盖原视频或已有用户文件。可用 FFmpeg 参数 `-vn -ar 16000 -ac 1 -c:a pcm_s16le` 将每段视频提取为 WAV；再以 Whisper.cpp 使用 `-m <模型> -f <WAV> -l zh -osrt -oj -ml 30 -sow -of <输出前缀>` 生成分段 SRT 和 JSON。不要加 `-nt`，否则此次程序生成的 SRT 时间失真。若程序无法处理中文路径，可将音频和模型复制到英文临时目录运行，再将结果保存至项目任务记录或其他约定输出目录。逐个检查字幕时间不超素材时长、按原声校正错字与分句；这些 SRT 仍是草稿，不能当作逐词时间或声称已经接入阿杜。
