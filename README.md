<p align="center"><img src="assets/brand/Luma-128.png" alt="" width="86"></p>
<h1 align="center">Luma Studio</h1>
<p align="center"><strong>让图像处理更直观，让创作更加自由。</strong></p>
<p align="center"><a href="README.md">简体中文</a>　·　<a href="README.en.md">English</a>　·　<a href="https://wanyi1234567777.github.io/LumaStudio/">产品官网</a></p>

<p align="center">
<a href="https://github.com/wanyi1234567777/LumaStudio/releases"><img alt="Release" src="https://img.shields.io/github/v/release/wanyi1234567777/LumaStudio?include_prereleases"></a>
<a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/License-MIT-187d72"></a>
<img alt="Windows x64" src="https://img.shields.io/badge/Windows-x64-1674ce">
<img alt="C++17 and Qt 6" src="https://img.shields.io/badge/C%2B%2B17-Qt%206-078563">
<img alt="Downloads" src="https://img.shields.io/github/downloads/wanyi1234567777/LumaStudio/total">
</p>
<p align="center"><strong><a href="https://github.com/wanyi1234567777/LumaStudio/releases/download/v1.0.0-beta.1/LumaStudio-1.0.0-beta.1-Windows-x64-Setup.exe">免费下载 Windows 安装版</a>　 · 　<a href="https://github.com/wanyi1234567777/LumaStudio/releases/download/v1.0.0-beta.1/LumaStudio-1.0.0-beta.1-Windows-x64-Portable.zip">绿色便携版 ZIP</a></strong>　 · 　<a href="https://github.com/wanyi1234567777/LumaStudio/releases/download/v1.0.0-beta.1/SHA256SUMS.txt">SHA-256</a></p>

![Luma Studio](website/media/social.jpg)

Luma Studio 是一款基于 C++17、Qt 6 和 OpenCV 开发的免费开源桌面照片编辑器。从调整曝光、滤波增强、图像分割到精细抠图和多图层合成，你可以在同一工作台完成日常照片编辑、课程实验与计算机视觉探索。处理在本地完成，无需账号，也无需上传照片。

> **1.0.0-beta.1** 适用于 Windows x64，建议 Windows 11。桌面界面为简体中文。测试版未签名，请验证下载文件并保留原片。

## 用一杯咖啡试试抠图

| 原片 | 修边、换底与变换后 |
| --- | --- |
| ![Coffee](website/media/coffee.png) | ![Composite](website/media/composition.png) |

打开 examples/Coffee.luma，在历史面板撤销或重做，观察杯碟的位置变化。若想从头练习，打开 examples/coffee.png，框选杯碟，用前景与背景笔修正，再放大检查边缘。 [拖动查看四组对比](https://wanyi1234567777.github.io/LumaStudio/#effects)

## 为什么选择 Luma Studio

| 工作流程 | 可以完成的操作 |
| --- | --- |
| 照片编辑 | 在深浅两套主题间切换。裁剪、旋转、缩放，调整亮度、曝光、对比度，应用局部调整或滤波，按住反斜杠查看原图。 |
| 智能抠图 | 用 GrabCut 标记前景与背景。借助颜色引导、边缘移动、平滑和羽化调整软蒙版，在黑白底检查轮廓。 |
| 图层与合成 | 切换可见性和锁定，控制不透明度与蒙版。拖动手柄移动、旋转、缩放，吸附对齐，添加纯色或图片背景。 |
| 修复 | 用消除笔修复局部瑕疵。关联补丁跟随主体变换，支持修复前后对照。 |
| 工程与导出 | 多文档切换，撤销、重做。用 .luma 保存原片、历史、图层和蒙版。单独导出透明主体或可见合成 PNG。 |
| 算法实验 | 比较滤波器的误差图、MSE 和 PSNR，观察分割、区域分析与检测结果。 |

| 放大至 400% 检查边缘 | 画布变换 |
| --- | --- |
| ![Edges](website/media/refine.webp) | ![Placement](website/media/place.webp) |

## 安装和使用

1. 从上方选择安装版，按提示完成当前用户安装。也可完整解压 ZIP，运行 LumaStudio.exe。无需开发环境。
2. 按 Ctrl+O 打开照片，应用调整，按 Ctrl+Z 或 Ctrl+Y 撤销或重做。
3. 在文件菜单保存工程，或导出 PNG。分享 .luma 前注意它包含原片与历史。

复杂边缘可能需要手工修整，连续画笔和修边可能延迟，大图占用较高。当前以 8 位 PNG 导出，不保留原片元数据。

## 文档与贡献

使用 MSVC x64、CMake 3.25+、Ninja、Qt 6.8.3 和 OpenCV 4.12.0 构建。设置 QTDIR 与 LUMA_OPENCV 后，在 PowerShell 7 中运行以下命令。

~~~powershell
. ./scripts/environment.ps1
cmake --preset Release
cmake --build --preset Release --parallel 4
ctest --preset Release
~~~

[安装](docs/Installation.md) · [快速上手](docs/QuickStart.md) · [常见问题](docs/FAQ.md) · [构建](docs/BuildGuide.md) · [架构](docs/Architecture.md) · [路线图](docs/Roadmap.md)

[贡献指南](CONTRIBUTING.md) · [Issues](https://github.com/wanyi1234567777/LumaStudio/issues) · [安全反馈](SECURITY.md) · [更新日志](CHANGELOG.md) · [Releases](https://github.com/wanyi1234567777/LumaStudio/releases)

自主开发代码采用 [MIT 许可](LICENSE)。Qt、OpenCV、Lucide、示例照片等保留各自的许可和署名。详见 [Third-party notices](THIRD_PARTY_NOTICES.md).

