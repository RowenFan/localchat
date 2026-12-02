# LocalChat 验收记录

日期：2026-10-20（Windows / Android）；2026-12-02（macOS，并合并官方上游）。基线：LocalSend v1.18.2 / `af0416be50770a97760f7070684bc667b759a15c`；2026-12-02 合并至官方 main `44f48f1`（1.19.0 之后）。
Flutter 3.41.9 / Dart 3.11.5 / Rust 1.97.1 / FRB 2.12.0 / sqlite3 3.5.2。
这是一份发布前本机开发验收记录，不代表五平台发布完成。
远程 CI 状态以对应提交的 GitHub Actions 为准，不能由本机测试结果推断。

## 平台矩阵

| 平台 | 构建 | native SQLite | 发现 / 手动地址 | 双向文字 | 大文件同时聊天 | 双方重启 | 原版互传 / 安装共存 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Windows x64，本机 | 最终 debug 通过 | 真实应用与 native smoke 均通过 | 真实 UDP 核心测试通过；含端口/scoped IPv6 的手动地址解析测试通过，原生输入 UI 未验证 | 两真实进程通过 | 128 MiB 上传期间双向文字通过 | 历史去重、文件卡片保留及离线重连补发通过 | 发布版 LocalSend 互传、安装器共存未验证 |
| Linux / Ubuntu 24.04 | CI 已配置；本机验收时未执行 | 未验证 | 未验证 | 未验证 | 未验证 | 未验证 | 未验证 |
| macOS 27.3（Apple Silicon），本机 | debug 通过（Xcode 27.2，最低系统提到 12.0） | 通过（沙盒版启动即建库） | 真实组播自动发现通过（多网卡、含回退端口）；界面手动输入 `IP:端口` 通过 | 两真实进程通过，含界面邀请、核对指纹与双向发送 | 128 MiB 上传期间双向文字通过 | 双方重启后历史与文件卡片保留；离线补发通过 | 发现 1.19.0 并标为“仅支持文件传输”，发送请求到达对方；接收与反向未验证 |
| Android | 本机 arm64 debug 通过（Lenovo L78121，Android 9），见[构建记录](localchat-build.md) | 通过（真实设备启动即打开） | 手动地址经 adb 隧道通过；自动发现未验证 | 通过（与 Windows 双向落库） | 未验证 | 未验证 | 未验证 |
| iOS | 无签名 debug CI 已配置；本机验收时未执行 | 未验证 | 未验证 | 未验证 | 未验证 | 未验证 | 未验证 |

Windows 运行探针使用两个独立便携配置和临时测试身份，程序化预授权后测试真实应用
outbox、HTTP 控制器、文件保存和 SQLite。文件上传由持有测试身份的探针发起；不是
点击 UI 的端到端发送测试。两进程位于同一主机，不等同于两台实体设备或五平台互通。

## 已取得证据

- 自动化应用测试：最终 **127 项通过**，包含真实数据库事务、迁移、邀请许可、
  去重、有限重试、附件映射、旧端不携带扩展、聊天不清空普通待发列表、关闭进度页后的迟到结果。
- 桥接测试：24 项通过，1 项 macOS 专用测试在 Windows 跳过；Rust responder 及过期决定
  测试通过。绑定重新生成，旧 LocalSend v2 测试与新证书绑定测试纳入完整核心测试。
- Windows 实际应用：双向文字、重复 ACK 不重复入库、两端终止后重启保留历史；
  128 MiB 文件传输尚未结束时双向文字已送达，接收文件长度和 SHA-256 一致，文件卡片重启后保留。
- HTTP 53317 占用时回退至实际空闲端口；UDP 仍使用 53317。桌面第二实例安全转交、
  异常退出释放锁、重启后重新发布端口均有实际进程验证。
- 分别覆盖 scoped IPv6 地址显示、同 IP 换证书不能继承权限、数据库写锁错误无成功 ACK、
  身份重置保留历史并撤销许可、部分拒绝/失败/取消及重复回调。模拟错误不冒充物理磁盘满。
- 最终离线恢复：确认对端在线后终止对端真实进程，16 秒内仅保留一次失败尝试；
  对端重启、实际端口重新发现后，原消息在第二次尝试送达一次。不是丢弃旧消息后新建重发。

详细日志保存在验收机器的仓库外工具目录，未纳入源码仓库。日志文件名：
`task7-done.log`、`task7-core-green.log`、`task7-isolates-tests.log`、
`final-app-analyze.log`、`final-app-tests.log`、`final-isolates-tests.log`、
`task8-core-tests.log`、`task8-windows-smoke.log`、`final-windows-build.log`、
`final-localchat-runtime.log`、`final-offline-runtime.log`。
`app/tool/localchat_runtime_probe.dart`、`localchat_file_runtime_probe.dart`、
`localchat_offline_runtime_probe.dart` 是可复用探针。
测试进程在脚本 finally 中关闭；测试身份不可打进发行包。

最后一个离线探针最初放在包外，无法解析 SQLite native assets，尚未进入队列检查即失败。
移到 `app/tool/`、从 `app/` 执行后通过；没有为探针修改产品 SQLite 加载方式。

## Android 实机记录（2026-10-20）

设备 Lenovo L78121（Flyme 8.1.0.0A / Android 9 / arm64-v8a），安装 arm64 debug APK。

- 已通过：构建、安装、启动、会话列表与附近设备页显示；手动地址（`adb reverse` 隧道
  `127.0.0.1:15817`）发现 Windows 端；双向文字落库且状态 `delivered`；手机向 Windows 发送
  `a1.png`、`c1.png` 两次均 `state=complete` 且字节数一致；Google 拼音输入法 4.5.2 安装后
  可正常输入中文。
- 未通过或未测：真实 Wi-Fi 下的自动发现、断网条件、前后台切换与睡眠恢复、大文件传输期间
  继续聊天、进程重启后历史与待发消息、与正式版 LocalSend 互传、独立安装/卸载。
- 已知问题：Windows 端在接收文件完成后画面全黑。原因已在 macOS 上查明并修复
  （见下文 macOS 记录“修复二”），Windows 上待复测。

## macOS 本机记录（2026-12-02）

环境：macOS 27.3 / Apple Silicon / Xcode 27.2，Flutter 3.41.9、Rust 1.97.1、CocoaPods 1.16.2。
本机有 Wi-Fi、Tailscale、OrbStack 网桥、代理虚拟网卡等多个接口。同机另装有发布版 LocalSend。

- 自动化：应用 129 项（含本次新增 2 项）、isolates 25 项全部通过（Windows 上跳过的 macOS 专用测试在此执行通过）；
  应用和 isolates 静态分析无问题。Rust core 151 项通过（含本次新增 1 项）；
  `event_backpressure.rs` 的子网扫描用例在 macOS 上失败，原因是它扫描 127.0.0.x 整段，
  而 macOS 回环只配置 127.0.0.1；不含本次改动的代码同样失败，CI 只在 Linux 跑 core 测试。
- 构建：Xcode 27 不再接受 macOS 11.0 / 10.15 的最低部署版本，已统一提到 12.0
  （Podfile 与 Runner 工程）。`flutter build macos --debug` 在 CocoaPods 模式下通过；
  本机 Flutter 全局开启 Swift Package Manager 时构建同样通过，但该迁移未提交。
- CI：补上 cargokit `build_tool` 依赖后，Linux、Windows 桌面任务和 Android 任务通过
  （Android 的 sdkmanager 改为完整路径调用）。macOS 与 iOS 任务无论 `macos-26` 还是
  `macos-15` 都显示 runner 未接单，GitHub 状态页正常，疑为账号层面的 macOS runner 限制。
- 两实例：A 为带 `DebugProfile.entitlements` 的沙盒 ad-hoc 签名版（数据在容器内），
  B 为改了包名的无沙盒便携副本。53317 被占用时自动回退到随机端口；B 通过真实组播发现 A。
  沙盒版的 App Group 使用 `group.` 前缀，ad-hoc 签名下启动和读写未见报错，正式签名仍需验证。
- 探针：双向文字与重复 ACK 去重通过；128 MiB 上传期间双向文字送达，文件逐字节一致落盘；
  对端停止后保留一次失败尝试，重启后经自动发现补发；两端同时重启后消息数、附件记录、
  已保存文件均不变。
- 界面（在前台接管屏幕操作，两个窗口并排）：
  - 附近设备自动发现、点击设备打开会话、历史显示。
  - 新身份之间：A 点“请求聊天” → B 列表出现“请求与你聊天” → “查看请求”弹窗显示的
    证书指纹与 A 本地身份逐位一致 → 接受 → 双向文字送达。A 靠轮询得知结果，
    轮询间隔 2/5/15/30 秒递增，最长约 30 秒后才显示可发送。
  - “通过 IP 连接”输入 `192.168.5.2:<端口>`，直接打开与该身份的已有会话并更新地址。
  - 聊天内附件：B 选 5 MiB 文件 → A 横幅“查看传输” → 接受 → 校验值一致，保存到沙盒容器的
    Downloads；拒绝后 B 卡片显示“文件已拒绝 · 重新选取文件发送”。
  - 输入中文与 emoji 后点发送，状态“已送达”且对端落库。回车在输入框内是换行。
- 与发布版 LocalSend 1.19.0（同机）：B 在附近设备中发现它，并标注“此设备仅支持文件传输”；
  从“发送文件”发出的请求到达对方并进入“等待响应”，随后由 B 取消。LocalSend 端的
  接收确认、实际落盘与反方向发送需要操作 LocalSend 界面，未做。
- 未验证：分享扩展、正式签名下的 App Group、Linux / iOS 实机。

修复一：对端在端口被占用时每次启动都换端口。重启后的公告若先从 IPv4 到达，旧的 IPv6
地址仍指向旧端口，却因“IPv6 优先”排在第一，发件箱会先用旧端口失败一次，消耗一次重试额度。
现在同一设备在新端口被确认时，其他端口上的地址会降为“不可达”，重新确认后恢复。
修复前三次复现均为第 3 次尝试送达；修复后三轮均在对端重启约 1 秒内第 2 次尝试送达。

修复二（接收完成后窗口全黑，即 Windows 记录里的已知问题，在 macOS 上稳定复现）：
聊天传输的进度页把上游的“回到首页”改成了“返回上一页”。点“完成”会先关闭会话并返回一次，
会话被清空又让仍在退场动画中的进度页重建，它判定“会话已不存在”再返回一次，
把首页也弹掉，只剩空白窗口。现在进度页和接收页都只离开自己这一页、且最多一次
（`app/lib/util/ui/leave_route.dart`，2 项测试，直接 pop 的写法两项都失败）。
修复后点“完成”和“拒绝”都正常回到聊天列表。Windows 上尚未复测。

## 合并官方上游与界面改版（2026-12-02）

- 合并官方 LocalSend main 的 136 个提交（1.19.0 之后，`44f48f1`）。其中与 LocalChat 相关的：
  HTTPS 验证过的设备不再接受 HTTP 地址（GHSA-hxmj-fjxh-v795）、按 IP 限制并发连接（总 64、每 IP 8）、
  收文件时自报指纹必须与客户端证书一致、isolate 数据流释放、旧快速保存设置导致的启动崩溃、
  文件名 NFC 规范化、Wayland / Num Lock、窗口置顶、“#尾号”地址输入。
- 冲突处理要点：翻译取上游新版后统一改名为 LocalChat 并保留聊天文案；换端口降级修复按上游新的
  “出站/入站”地址状态重写（旧端口地址从“可达”降为“未测”）；聊天附件仍只认客户端证书指纹；
  启动流程保留 LocalChat 的单实例转交与聊天数据库；发布与构建工作流按 LocalChat 产物改名，
  WinGet 发布限定只在官方仓库运行，AppImage 自动更新地址指向本仓库。FRB 2.12.0 重新生成绑定。
- 聊天层“全部身份共享上限 64”的集成测试改为单元测试：同一台机器上，上游的每 IP 上限先生效，
  集成测试已无法构造该场景。
- 验证：Rust core 全部通过（除 macOS 上原本就过不了的 127.0.0.x 子网扫描用例）；CLI 60 项、
  桥接层 4 项、isolates 36 项、应用 192 项通过；静态分析无问题。macOS 两实例：双向文字、
  128 MiB 传输期间聊天、逐字节一致、离线补发两轮均第 2 次约 1 秒送达。
- 界面改版：照 Dribbble 上 Riotters 的 Desktop Messenger App 重做聊天界面（会话头像与消息预览、
  气泡、胶囊输入框、默认配色改为中性灰加紫色）。会话列表的消息预览通过 `last_sequence` 联表读取，有数据库测试。
- 体验修复：邀请结果在聊天页打开时前 2 分钟每 3 秒查询一次（原来递增到 30 秒）；桌面窗口重新获得
  焦点时不再清空附近设备；输入框提示改为显示本平台的发送快捷键。
- 新消息系统通知（桌面）：新存入的文字（非重复投递）在窗口未聚焦、最小化或在托盘时弹系统通知，
  点通知打开对应会话。使用 flutter_local_notifications 22.3.3（23.x 需要 Flutter 3.44），
  Android 构建因此开启 core library desugaring。**未在真实桌面上验证**：本次验证时屏幕锁定，
  系统日志中未见通知请求，可能因窗口从未获得焦点时生命周期仍为前台而被跳过，需解锁后实测。

## 尚需实机验收

1. 在保留局域网的条件下断开外网，确认五平台发现、手动地址、双向消息和文件传输；
   当前未修改用户网络、VPN 或防火墙。
2. Android/iOS 前后台、局域网权限拒绝后恢复、Wi-Fi 切换、真实 IPv6 scope、
   手机睡眠后的重新发现与补发。移动端保证范围是应用打开期间。
3. 与正式发布的 LocalSend 双向传文件，以及独立安装、卸载、自启动、分享扩展和系统权限。
   兼容协议测试不能替代发布版程序实测。
4. 原生界面截图、邀请接受流程和聊天文件接受/取消的人工交互。Computer Use 获取窗口
   时等待应用授权超时，未声称完成视觉验收；已有窄屏/宽屏、粘贴与导航 widget 测试。
5. Apple 签名/App Group/组播 entitlement、Windows 安装器及发布签名。CI 只产测试构建。

## 最终验证

应用和 isolates 静态分析均无问题；应用 127 项通过；isolates 24 项通过、1 项 macOS
专用测试在本机跳过。Rust core 150 项通过，默认跳过 1 项要求真实 LAN 组播的用例；
该组播用例在任务 2 已显式执行通过。core clippy 和 bridge/CLI 检查通过，clippy 仍有
上游样式警告。Windows 原生 SQLite 集成 smoke 1 项通过；最终普通应用重新构建通过。

一次独立整分支审查报告六项 Important，无 Critical、无单列 Minor。六项均已修复：
手动端口、异常时间戳渲染、发现状态过期与失联重试、Linux glibc 声明、附件新消息重发、
拒绝邀请后的名额回收。对应回归测试先失败再通过，最终完整套件为绿色；没有用第二次
评审代替测试。未执行的平台和原生交互项目维持上面的“未验证”标记。

本机开发预览包：`build/preview/LocalChat-Windows-x64-dev-2026-10-20.zip`。
解压后运行 `Start-LocalChat.cmd`，也可打开同目录 `localchat.exe`。这是 Debug 构建，
不是已签名安装包；其他 Windows 电脑的运行库兼容性未验证。包内 `localchat-data` 为空，
不含测试身份或历史，首次启动自行生成身份。
公开下载见[本项目 Releases](https://github.com/Jaron-admin/localchat/releases)；
远程构建结果见[GitHub Actions](https://github.com/Jaron-admin/localchat/actions/workflows/localchat-ci.yml)。
