# VoidLink · iPhone 自用构建

在 **Actions → Build VoidLink IPA → Run workflow** 手动发起构建。在本次运行的 **Artifacts** 下载对应的产物，解压外层 ZIP，将里面的 IPA 拖入 Sideloadly 签名。产物保留 1 天，下载后可直接复用 IPA 续签。

| 构建选项 | 下载产物 | 包体 |
| --- | --- | --- |
| `27.2-duo-plus` · 圆角保护 | `VoidLink-Duo-Plus-Release` | `VoidLink-Duo-Plus.ipa` |
| `27.2` · 上游原版（默认） | `VoidLink-Duo-Release` | `VoidLink-Duo.ipa` |
| `26` · 旧版工具链 | `VoidLink-iOS-Release` | `VoidLink.ipa` |

更新已安装的版本时，请使用原 Apple 账号、相同的 Bundle ID 和自动续签选项，直接覆盖安装。这样 Sideloadly 会[更新续签缓存](https://sideloadly.io/faq)。新旧 IPA 的文件名不同，但仍是同一个应用。

### Duo Plus：让串流画面的四角露出来

在 **设置 → 视频 → 圆角保护（仅展开时）** 调节「内屏画面比例」。默认开启，比例为 **96%**，即上下左右各留出对应边长的 2%。如果电脑窗口的关闭按钮仍被挡住，试试 95% 或 94%。范围 90%–100%，每次 1%；关闭开关或调到 100% 即可还原。

只在手机完全展开时等比缩小并居中显示本机串流画面，同步调整触控坐标。外屏、半展开、外接显示器和应用菜单保持原大小，电脑分辨率不变。设置保存在这台设备上。

Plus 以[首次 Duo 构建的源码](https://github.com/The-Fried-Fish/VoidLink-previously-moonlight-zwm/tree/741a8c43729eb94aa598090ee062b2998d2991a1)为基准。在含子模块的同一提交上运行 `bash /path/to/duo-plus/apply.sh` 即可应用[源码补丁](duo-plus/corners.patch)。两份文件也随 Plus 构建产物提供。

### 为什么要换 SDK

使用 iOS 26 SDK 构建的应用在 Duo 展开时会被系统限制在内屏中央。按[苹果的适配说明](https://developer.apple.com/iphone-duo/prepare/)，使用 iOS 27.1 或更高版本的 SDK 才能完整利用两块屏幕。Duo 构建会核对应用 Info.plist 和主可执行文件中的 SDK 版本，均须为 27.2。串流视频是否留黑边还取决于主机输出的宽高比。

### 在模拟器里检查

在 Actions 单独运行 **Preview VoidLink on iPhone Duo**，使用 Xcode 27.2 和 iOS 27.1 的 Duo 模拟器。下载 `VoidLink-Duo-Preview` 查看结果。

- `revision` 填 `Duo-Plus`：应用与真机包相同的补丁，再插入仅限模拟器的校准画面。在同一进程中检查外屏、完全展开、半展开、合上、再次展开。每次保留截图和视频图层、输入区域、17 个采样位置的测量结果。设置测试使用实际视频设置项，覆盖开关、滑块边界、手柄步进和重新读取设置。图中四个叉号是定位标记，不需要连接电脑主机。
- `revision` 填上游提交号或分支名：预览原版首页，对比 `outer.png` 和 `inner.png`。

预览只在临时运行器里编译并使用[固定版本的 hinge 模拟器工具](https://github.com/artemnovichkov/hinge/tree/06cb720276281da7f1aadd3874acb0d0ae5eb2b5)，不会修改或重新生成真机包。

工作流使用标准 macOS 运行器。除 Plus 外均原样编译 [VoidLink 的 Integration 分支](https://github.com/The-Fried-Fish/VoidLink-previously-moonlight-zwm/tree/Integration) 及其子模块。真机 IPA 为未签名的非官方 Release 包，不使用 Apple 账号、证书或描述文件。上游项目及 Plus 修改采用 [GPL-3.0](https://github.com/The-Fried-Fish/VoidLink-previously-moonlight-zwm/blob/Integration/LICENSE.txt)；构建产物附带许可证和记录源码提交、子模块版本、工具链及构建链接的 `Source.txt`。
