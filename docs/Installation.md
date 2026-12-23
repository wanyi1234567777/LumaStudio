# 安装与卸载

从 [正式版本页](https://github.com/wanyi1234567777/LumaStudio/releases/tag/v1.0.0-beta.1) 选择 Windows x64 文件和 SHA256SUMS.txt。推荐 Windows 11。此 Beta 未签名，Windows 可能提示未知发布者。请保留系统安全设置。在下载目录中运行以下命令，对照清单中的完整哈希。来源可疑或不一致时不要运行。

~~~powershell
Get-FileHash .\LumaStudio-1.0.0-beta.1-Windows-x64-Setup.exe -Algorithm SHA256
Get-FileHash .\LumaStudio-1.0.0-beta.1-Windows-x64-Portable.zip -Algorithm SHA256
~~~

安装版可选择中文或英文。使用默认的当前用户目录或单独的空目录，安装后从桌面或开始菜单启动。关闭程序再覆盖安装。可从 Windows 设置的已安装应用中卸载。个人作品应保存在安装目录之外，卸载不会清理照片目录或偏好设置。

便携版请完整解压，再启动 LumaStudio.exe。仅复制 EXE 会缺少动态库。若启动异常，请先检查解压完整性、平台插件与系统版本，使用官方包重新解压到空目录。无需下载 Qt 源码附件，编辑无需联网。
