# mac-key-input

**解决普通 AI Agent 无法在 UU 远程中输入命令或点击、滚动的问题。**

目标：补齐普通 AI Agent 在 UU 远程中的按键、点击和滚动能力。

当 AI Agent 能看到远程 Windows 桌面，却无法点击画面或在远程终端输入字符时，普通的文字注入和剪贴板粘贴可能都不管用。mac-key-input 提供 macOS 原生键码输入与可复用 Skill，让 Agent 也能像人一样逐键输入命令，而不是只能看着屏幕。剪贴板不同步同样是适用场景。

[English](README.en.md)

## 原理

普通粘贴依赖剪贴板，部分软件也会忽略直接注入的 Unicode 文本。本工具把可打印 ASCII 字符映射为 macOS ANSI 虚拟键码，使用 Swift 和 CoreGraphics 的 `CGEvent` 依次发送按下、松开事件；同时用 Shift 标志生成大小写和符号。它也能发送显式指定坐标的单次左键点击及垂直滚轮事件，不读取剪贴板、不监听或记录键盘和鼠标、不联网。

在 UU 远程控制 Windows 的场景实测：剪贴板无法同步时，成功在远程记事本输入英文、数字、标点和换行。不同远程软件、键盘布局和安全设置可能表现不同，必须实际验证。不是对任何第三方工具内部实现的复刻。

## 快速开始

需要 macOS、Xcode 命令行工具（`xcode-select --install`）和 ABC / US 英文输入源。

```bash
git clone https://github.com/lixiyu/mac-key-input.git
cd mac-key-input
scripts/mac-key-input --self-test
scripts/mac-key-input --binary-path
```

首次调用会编译 Swift 源码；后续复用固定位置的可执行文件。

### macOS 辅助功能权限（必读）

1. 在本机终端运行 `scripts/mac-key-input --request-access`，根据 macOS 提示打开系统设置。
2. 打开「系统设置 → 隐私与安全性 → 辅助功能」。
3. 如果小工具不在列表中，点击下面的 **+**。按 **Command + Shift + G**，粘贴 `--binary-path` 返回的完整路径，选择 **不带 .swift 后缀的可执行文件**。
4. 确认是你自己编译且信任的这个工具，亲自打开它的开关（如果要解锁，请自行验证身份）。
5. 再运行 `scripts/mac-key-input --check`，应显示 `Event posting access: true`。如果仍然是 false，请核对运行环境与实际被授权的程序；不要绕过系统授权。重新编译或移动程序可能需要重新授权。

不用时可关闭该程序的辅助功能开关。没有授权时工具会直接停止，不尝试发送按键或鼠标事件。

## 使用

将目标应用切至前台、点击确切的输入框，并切成 ABC/US。微信输入法等中文输入法可能拦截按键，因此默认检查当前输入法并拒绝在非 ABC/US 下输入。

可选参数 `--auto-abc` 会在获得用户许可后临时切换到系统已启用的 ABC 或 US 输入源，确认切换成功再输入；结束时若目标仍在前台且输入法未被用户手动改动，则尝试恢复原输入法。如无已启用的英文输入源或切换失败，停止并提示用户。不会添加输入法或更改输入法列表。

```bash
scripts/mac-key-input --auto-abc --type com.netease.uuremote 'Dot-test 123'
```

以下示例以 UU 远程为例：先在远程记事本测试，不要直接在生产终端尝试。

```bash
scripts/mac-key-input --dry-run com.netease.uuremote 'Dot-test 123'
scripts/mac-key-input --type com.netease.uuremote 'Dot-test 123'
# 只在确认目标仍是记事本、且确实需要换行时：
scripts/mac-key-input --key com.netease.uuremote RETURN
```

如果从本机终端手工运行，必须给自己留出切换到目标应用的时间，例如：

```bash
sleep 5; scripts/mac-key-input --type com.netease.uuremote 'Dot-test 123'
```

- 普通输入：95 个可打印 ASCII 字符，包括空格、引号、括号、美元符号等；不支持中文、Unicode 或内嵌换行。
- 独立按键：RETURN、BACKSPACE、UP、DOWN、LEFT、RIGHT、SHIFT、ESCAPE。SHIFT 可用于远端常见的中英文切换，Agent 应先尝试已验证的切换方式，观察是否生效，不行再请用户介入；没有 Ctrl、Option、Command 等任意组合快捷键。
- 部分远程软件可能忽略 Shift 标志，导致大写及特殊符号输入不正确。在这种情况下，可测试 `--physical-shift --type`，显式按下和松开 Shift；先用无害字符验证，不要直接执行长命令。ToDesk 的 Windows PowerShell 已实测：普通 Shift 标志会丢失；显式 Shift 按下/松开后，包含大小写与 URL 特殊符号的约 530 字符命令完整输入并成功下载文件。
- 目标应用不是前台时拒绝发送；输入途中失去前台时停止。应用内部的输入框仍需要用户或 Agent 核对。
- 字符串输入不会自动按回车。终端命令必须先核对，再单独执行；不要通过命令行参数输入密码或密钥。
- 工具报告的是事件发送，不代表远端一定收到，必须观察实际结果。

## 鼠标点击与滚动

当普通鼠标控制无法操作已授权的远程窗口、用户明确允许使用原生事件时，可使用以下命令。先切到目标应用，查看实际前台应用、显示器和窗口的全局坐标：

```bash
scripts/mac-key-input --mouse-info
scripts/mac-key-input --dry-run --click com.netease.uuremote 100 200
scripts/mac-key-input --click com.netease.uuremote 100 200
scripts/mac-key-input --dry-run --scroll com.netease.uuremote 100 200 -400
scripts/mac-key-input --scroll com.netease.uuremote 100 200 -400
```

坐标示例仅用于说明语法，不能直接当作实际点击位置；必须从最新画面核对。坐标采用 macOS 全局屏幕点（主显示器左上角为 0,0），不是 Retina 截图的原始像素；须按窗口原点、截图裁剪及缩放比例换算。点击是单次左键；滚动使用带符号的垂直像素数，正值向上、负值向下，范围 -1200～1200（不含零）。不支持拖动、缩放或组合按键。干跑仅验证参数，不发事件；实际执行会检查辅助功能权限、目标应用前台、坐标在活动屏及未被其他窗口遮挡的目标正常窗口内。鼠标不依赖输入法。工具报告事件已发送不代表远端已收到，仍须核对真实结果。

## Agent Skill

将本仓库作为 Skill 目录使用，入口是 [SKILL.md](SKILL.md)。例如将整个仓库放入平台的 Skill 搜索目录，或从 Agent 明确引用该路径。遵循平台自身的操作权限和确认规则。

## 测试与许可证

`scripts/smoke-test.sh`：编译、95 字符映射、特殊字符、点击/滚动干跑及拒绝非法输入，全程不发实际交互事件。UU 远程的实际字符及换行测试已由用户现场确认，方向键与退格、自动切换输入法尚未逐一实测；新增鼠标功能已通过编译与非交互验证，并实测 UU 远程窗口单次左键点击成功、macOS TextEdit 合成文本双向滚动成功（可见字符起点 0 → 1325 → 745）。远程滚轮行为仍需在具体目标环境中复核。

MIT License.
