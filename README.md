# VoidLink · iPhone 自用构建

在 **Actions → Build VoidLink IPA → Run workflow** 手动发起构建。任务会拉取 [VoidLink 的 Integration 分支](https://github.com/The-Fried-Fish/VoidLink-previously-moonlight-zwm/tree/Integration) 和对应子模块，在标准 macOS 运行器上编译 iPhone 真机 Release 版。

构建成功后，在本次运行的 **Artifacts** 下载 `VoidLink-iOS-Release`，解压外层 ZIP，把其中的 `VoidLink.ipa` 拖进本机的 Sideloadly 签名安装。构建产物保留 1 天。续签时可以复用已保存的 IPA，更新源码才需要重新构建。

这不是官方发行版。工作流不使用 Apple 账号、证书或描述文件，不修改应用功能。上游项目采用 [GPL-3.0](https://github.com/The-Fried-Fish/VoidLink-previously-moonlight-zwm/blob/Integration/LICENSE.txt)；构建产物附带许可证及 `Source.txt`，其中列出本次对应的源码提交、子模块版本和构建记录。
