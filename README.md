# 秒薪 · SecondPay

在 macOS 或 Windows 桌面上看今天赚了多少钱。挂件按北京时间每秒更新金额、已计薪时长和进度。开启午休扣除后，午休期间进度会停住，下班时间保持不变。

| macOS | Windows |
| --- | --- |
| <img src="docs/preview.png" alt="秒薪 macOS 挂件" width="332"> | <img src="docs/windows.png" alt="秒薪 Windows 挂件" width="332"> |

## 下载安装

[最新版本与校验值](https://github.com/albert-lily/SecondPay/releases/latest)

| 平台 | 下载与使用 |
| --- | --- |
| macOS 14+ · Intel / Apple Silicon | [通用版 ZIP](https://github.com/albert-lily/SecondPay/releases/latest/download/SecondPay-macOS-Universal.zip)，解压后将「秒薪.app」拖入「应用程序」 |
| Windows 10 / 11 · .NET Framework 4.x | [便携版 ZIP](https://github.com/albert-lily/SecondPay/releases/latest/download/SecondPay-Windows.zip)，解压后双击 SecondPay.exe |

macOS 版使用临时签名，未经 Apple 公证。Windows 版未做发布者签名。系统可能会提示无法验证发布者。

## 在 Mac 上自行构建

支持 macOS 14 及以上，兼容 Apple Silicon 和 Intel。构建需要 Apple 命令行开发工具中的 Swift、macOS SDK 和 Python 3。无需安装第三方依赖。

```bash
git clone https://github.com/albert-lily/SecondPay.git
cd SecondPay
./build.sh
open "build/秒薪.app"
```

构建脚本会渲染图标和预览图，编译两个架构的可执行文件并进行本地临时签名。可以把生成的「秒薪.app」拖到「应用程序」文件夹。构建产物未经 Apple 公证。

## 在 Windows 上自行构建

下载源码，在项目根目录用 PowerShell 运行下面的命令。脚本使用 .NET Framework 自带的 C# 编译器，无需安装 NuGet 依赖。

```powershell
.\windows\build.ps1 -Test
```

输出位于 `windows/build/`。测试会启动挂件和设置窗口，验证计薪、午休开关和本地设置读写。Windows 源码和资源在 [windows](windows/) 中。窗口采用 WinForms，背景和图标与 macOS 版本共用设计。

## 使用

1. 首次启动显示示例金额。点右上角「设置」，选择日薪、月薪、年薪或时薪，填写金额。
2. 选择「按作息计时」，分别设置上下班时间。需要扣除午休时，打开开关并填写午休区间。
3. 拖动金额或空白处移动挂件。图钉切换置顶，眼睛隐藏金额，点击费率行可切换秒薪、分薪和时薪。

macOS 挂件默认停在桌面层，从菜单栏的 ¥ 图标选择「显示挂件」。Windows 版默认是无边框小窗，双击系统托盘里的金币图标可唤回。右键挂件或托盘图标可以重置位置、设置或退出。

**按作息计时** 会从当天上班时刻补算，按北京时间跨日归零。工作日从周一连续计算，支持每周 1 到 7 天。当前仅支持同一天内的班次和一段午休，未内置节假日和调休。

**手动计时** 从点击开始时累计，支持暂停、继续和重置，达到设定工时后停止。电脑休眠时继续计时，正常退出时暂停。

## 午休如何影响收入

例如日薪 720 元，上班 09:00，下班 18:00，午休 12:00–13:30。扣除午休后全天计薪 7.5 小时，14:15 已计薪 3 小时 45 分钟，进度为 50%，已赚 360 元。关闭午休扣除后全天计薪 9 小时。两种设置都在 18:00 达到 720 元。

按日薪计算时，进度等于已计薪秒数除以全天计薪秒数，已赚金额等于日薪乘以进度。月薪按每月 4.33 周换算，年薪按每年 52 周换算。此工具仅作模拟，不计税费和加班。

## 隐私

无需账户或网络连接。薪资、作息、窗口位置和计时状态在 macOS 上保存在用户偏好设置中，在 Windows 上保存在本机的 `%LOCALAPPDATA%\SecondPay\settings.xml` 中。隐藏金额仅影响界面显示。

## 开发与测试

```bash
./test.sh
```

脚本在上海和洛杉矶两个时区运行测试，覆盖薪资换算、午休边界、下班封顶、跨日、休息日、旧版设置迁移和手动计时。计薪逻辑在 [Engine.swift](Engine.swift)，桌面窗口和菜单栏在 [App.swift](App.swift)，界面在 [Card.swift](Card.swift) 和 [Settings.swift](Settings.swift)。

灵感来自 [实时薪资计算器](https://salary.js.org/)。macOS 版使用 SwiftUI 和 AppKit，Windows 版使用 C# 和 WinForms。

[MIT License](LICENSE)
