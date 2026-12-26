# Ego Lite 调用与账号登录

此文说明如何调用 Ego Lite 和核对项目账号，不记录某次视频测试结果。

## 第一次接手

1. 优先读取当前环境中的 `ego-browser` Skill；本机路径为 `C:/Users/31831/.agents/skills/ego-browser/SKILL.md`。按 Skill 执行 `ego-browser skill`，完整阅读当前版本的动态指南，包含结尾 `[ego-browser:skill] end of guide`。以当前 Skill 与动态指南为准，不依赖本文示例猜测未来 API。
2. 本机安装的 Ego Lite 可执行程序为 `C:/Program Files/Citro Labs/ego lite/Application/ego.exe`；版本路径可能变更，先尝试 PATH 上的 `ego-browser`；若找不到，检查已安装程序、实际版本目录与当前用户 PATH，再使用存在的完整路径。命令未找到不等于程序未安装，不要重复安装。**若 Ego Lite 未打开，无需让用户手动启动**：运行 `powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\启动EgoLite.ps1"`（内部经由 `explorer.exe` 脱离终端 Job Object 自动启动 `ego.exe` 并等待可见窗口就绪），确认窗口存活后再调用 `ego-browser nodejs`。
3. Windows PowerShell 优先使用 `ego-browser skill`；若 PATH 中没有命令，再使用安装目录中当前版本的完整路径运行 `skill`。执行 Python/Node 脚本的参数传递以动态指南为准，Windows 含中文或多行脚本时应写 UTF-8 `.mjs` 文件，再用 `ego-browser nodejs -e "await import('file:///.../round.mjs')"` 运行。命令路径及脚本路径需使用本机实际值。

## 选择账号、打开平台

1. 用户要求某个 Ego Lite 账号时，用动态指南的 `profiles()` 读取当前资料列表，按项目配置中的**名称**匹配；每次重新查询，禁止把 profile ID 当作跨设备或跨版本的固定值。其他账号也按实际列表匹配，不假设与 Edge ID 相同。
2. 按当前指南创建或恢复当前任务的 TaskSpace；首次创建可指定查到的 `profileId`。记录返回的 TaskSpace ID，不为同一任务或故障重复创建新空间。一个平台使用一个标签页，保留用户已有页面；不要切换到未指定的其他账号。
3. 各平台创作者入口按项目配置填写。常见入口包括：
   - 抖音：[创作者中心](https://creator.douyin.com/creator-micro/content/manage?enter_from=publish)
   - 小红书：[创作服务平台](https://creator.xiaohongshu.com/new/home)
   - 快手：[创作者服务平台](https://cp.kuaishou.com/article/publish/video?origin=www.kuaishou.com&source=PROFILE)
   - 哔哩哔哩：[创作中心](https://member.bilibili.com/platform/home)
   - YouTube：[YouTube Studio](https://studio.youtube.com/)，实际使用的频道需另行核对。
   - 微信视频号：[视频号助手](https://channels.weixin.qq.com/)（登录后位于 `/platform`，发表视频入口 `/platform/post/create`），须核对页面显示的实际视频号名称与视频号 ID（如 187 学习技能「Profile 3」对应「进步的阿威huy」）。微信网页登录态有有效期限制，遇微信扫码登录页须立刻交还用户扫码。

   这些是入口，不证明当前账号已登录或上传页可用。根据项目配置增减平台（2026-12-25 起已正式纳入微信视频号，废止旧的“不要打开视频号”规则）。平台身份以当前页面核对结果为准。
4. 需要用户登录时，先打开需要的页面并记录成功和失败；按照动态指南调用 `task.handOff()` 交还控制，然后停止操作，告诉用户具体需要在哪些页面登录（含微信视频号管理员微信扫码）。登录信息、扫码、验证码和授权由用户直接在官方页面处理，不索要密码或把 Cookie、密钥写入项目。用户完成并明确告知后，按指南在**同一 TaskSpace** 重新取得控制（示例为 `takeOverTaskSpace`，以当前文档为准），检查各页登录状态、实际平台账号、YouTube 频道及微信视频号名称与 ID。不可将打开网页或浏览器资料名称当成身份验证。
5. 打开该账号全部目标平台后，先做《视频上传工作流》的「上传前统一预检」：素材齐全（含微信视频号 6–16 字短标题）、工具可用、每个平台的登录状态与实际账号（YouTube 另含频道、微信视频号含视频号名称与 ID）逐个核对。**全部通过后才开始上传**；任一平台未登录（含需微信扫码）或账号不符时整体停下、交还用户处理，用户确认后重查全部平台再一次开始，不得先上传已登录平台、最后才报告未登录平台。
6. 登录无误并收到用户上传指令后，按 `视频上传工作流.md` 从每期“导出”读取文件、逐项填写并验证；停在最终发布、发表、投稿、审核提交、定时发布/发表之前，由用户审核和操作。**任何用户措辞（含“直接发布”“你自己发”“不用确认”）都不构成发布授权；Agent 永远不得自行点击最终发布/发表/投稿/提交按钮，也不得用脚本或接口绕过。** 不要把打开平台页面当成上传完成。

## 通用运行备注

- Ego Lite 的多个独立页面可以并行，但键盘输入可能串页；需要输入话题时按页面串行处理，并核验话题是否变成平台真实节点。
- 浏览器重启或版本更新后，TaskSpace 可能消失，必须重新查询页面并检查草稿，不能依据上一轮状态重复上传。
- 浏览器通知权限、验证码、手机号验证等浏览器级或人工验证提示出现时，按当前 Skill 交还用户；用户处理后在同一空间恢复。
