# Windows x64 build

Use a short checkout directory with no spaces for the build tools. The application itself supports Chinese paths and spaces. The tested local configuration is Visual Studio Community 2026 MSVC 14.51 with Desktop development with C++, Windows SDK 10.0.26100.0, CMake 3.25 or newer, Ninja and PowerShell 7. The Windows workflow uses VS 2022.

1. Install the official [Qt 6.8.3 MSVC 2022 x64](https://download.qt.io/archive/qt/6.8/6.8.3/) desktop kit including Shader Tools, Declarative, SVG, tools and base. Verify bin/qsb.exe and bin/windeployqt.exe.
2. Extract the [OpenCV 4.12 Windows package](https://github.com/opencv/opencv/releases/tag/4.12.0) including Debug and Release world libraries. Use the vc16 directory containing bin and lib. Do not point to the Python wheel.
3. Set the following paths to your actual SDK directories. Use a fresh shell per configuration.

~~~powershell
$env:QTDIR = (Resolve-Path ../Qt/6.8.3/msvc2022_64).Path
$env:LUMA_OPENCV = (Resolve-Path ../opencv/build/x64/vc16).Path
. ./scripts/environment.ps1
cmake --preset Release
cmake --build --preset Release --parallel 4
ctest --preset Release --output-on-failure
./build/Release/LumaStudio.exe
~~~

Repeat with Debug in place of Release. The 15 CTest cases include two probes, pixel tests, asynchronous execution, software fallback, projects and layer replay. A Windows interactive desktop is recommended. For software rendering set QT_QUICK_BACKEND to software before launching. No Python or browser is required by the editor.

## 发行

在 PowerShell 7 中设置以上两个环境变量。安装 NSIS Unicode 3.x 或使用 Windows 工作流里的固定版本与摘要。将 makensis.exe 放在 PATH 后运行以下命令。

~~~powershell
./scripts/build-release.ps1
~~~

脚本创建带时间戳的 build/stage8/release-* 子目录，编译、执行 Release CTest、部署、生成安装包和 ZIP、检查 SHA-256 并用临时目录运行便携版。可通过 -Compiler 指定 makensis.exe 完整路径。仅在独立的空白测试用户环境中追加 -InstallTest，脚本会创建当前用户快捷方式和卸载项，重装后卸载并核对个人文件。检测到既有安装会停止。脚本保留本机验收目录。

维护者更新 VERSION.txt、更新日志和下载文案后创建匹配版本的 v 标签。发布任务重新获取并验算 licenses/qt-sources.sha256 所列 Qt 源码，再上传所有文件。升级依赖时同时更新许可与摘要。首次 Beta 使用单独验收的本机二进制。网站静态文件位于 website，使用相对路径。
