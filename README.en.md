<p align="center"><img src="assets/brand/Luma-128.png" alt="" width="86"></p>
<h1 align="center">Luma Studio</h1>
<p align="center"><strong>Edit intuitively. Create freely.</strong></p>
<p align="center"><a href="README.md">简体中文</a>　·　<a href="README.en.md">English</a>　·　<a href="https://wanyi1234567777.github.io/LumaStudio/">Website</a></p>

<p align="center">
<a href="https://github.com/wanyi1234567777/LumaStudio/releases"><img alt="Release" src="https://img.shields.io/github/v/release/wanyi1234567777/LumaStudio?include_prereleases"></a>
<a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/License-MIT-187d72"></a>
<img alt="Windows x64" src="https://img.shields.io/badge/Windows-x64-1674ce">
<img alt="C++17 and Qt 6" src="https://img.shields.io/badge/C%2B%2B17-Qt%206-078563">
<img alt="Downloads" src="https://img.shields.io/github/downloads/wanyi1234567777/LumaStudio/total">
</p>
<p align="center"><strong><a href="https://github.com/wanyi1234567777/LumaStudio/releases/download/v1.0.0-beta.1/LumaStudio-1.0.0-beta.1-Windows-x64-Setup.exe">Download Windows installer</a>　 · 　<a href="https://github.com/wanyi1234567777/LumaStudio/releases/download/v1.0.0-beta.1/LumaStudio-1.0.0-beta.1-Windows-x64-Portable.zip">Portable ZIP</a></strong>　 · 　<a href="https://github.com/wanyi1234567777/LumaStudio/releases/download/v1.0.0-beta.1/SHA256SUMS.txt">SHA-256</a></p>

![Luma Studio](website/media/social.jpg)

Luma Studio is a free, open-source desktop photo editor built with C++17, Qt 6 and OpenCV. Adjust exposure, compare filters, refine selections and combine layers in one workspace. Use it to edit a photo or explore a computer vision algorithm. Processing stays local, with no account or image upload required.

> **1.0.0-beta.1** runs on Windows x64. Windows 11 recommended. The desktop interface is in Simplified Chinese. This beta is unsigned. Verify your download and keep your originals.

## Try a cutout with a cup of coffee

| Original | Refined, repositioned and composited |
| --- | --- |
| ![Coffee](website/media/coffee.png) | ![Composite](website/media/composition.png) |

Open examples/Coffee.luma and step through history to see the composition change. To start from scratch, open examples/coffee.png, draw a box around the cup and saucer, correct the selection with foreground and background strokes and zoom in to inspect the rim. [Explore four interactive comparisons](https://wanyi1234567777.github.io/LumaStudio/#effects)

## Inside Luma Studio

| Workflow | What you can do |
| --- | --- |
| Photo editing | Crop, rotate, resize, change brightness, contrast and exposure, apply local adjustments and filters. Hold backslash to see the original. Choose a light or dark workspace. |
| Cutout | Mark foreground and background with GrabCut. Refine the soft mask using color guidance, edge shift, smoothing and feathering. Inspect it on black and white. |
| Layers | Toggle visibility and lock, edit masks and opacity, snap into alignment, transform with handles and add solid or image backgrounds. |
| Repair | Remove blemishes with a local repair brush. Linked patches move with their subject. Compare the repair to its source. |
| Projects | Switch documents, undo and redo. Keep originals, history, layers and masks in .luma projects. Export the isolated subject or the visible composite as PNG. |
| Experiments | Compare filter error maps, MSE and PSNR. Explore segmentation, region analysis and detection results. |

| Inspect at 400% | Transform on canvas |
| --- | --- |
| ![Edges](website/media/refine.webp) | ![Placement](website/media/place.webp) |

## Getting started

1. Run Setup for the current user or extract the entire ZIP and run LumaStudio.exe. No development environment required.
2. Open an image with Ctrl+O, apply an edit and use Ctrl+Z or Ctrl+Y to undo or redo.
3. Use 保存工程 to save an editable project or export PNG. A shared project contains source material and history.

Difficult edges may need manual cleanup. Continuous brushing and edge refinement may lag. Large images need substantial memory. PNG export is 8-bit and does not preserve original metadata.

## Documentation and contribution

Build with MSVC x64, CMake 3.25+, Ninja, Qt 6.8.3 and OpenCV 4.12.0. Set QTDIR and LUMA_OPENCV as described in the build guide, then run in PowerShell 7.

~~~powershell
. ./scripts/environment.ps1
cmake --preset Release
cmake --build --preset Release --parallel 4
ctest --preset Release
~~~

[Installation](docs/Installation.md) · [QuickStart](docs/QuickStart.md) · [FAQ](docs/FAQ.md) · [BuildGuide](docs/BuildGuide.md) · [Architecture](docs/Architecture.md) · [Roadmap](docs/Roadmap.md)

[Contribute](CONTRIBUTING.md) · [Issues](https://github.com/wanyi1234567777/LumaStudio/issues) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md) · [Releases](https://github.com/wanyi1234567777/LumaStudio/releases)

Original code is [MIT licensed](LICENSE). Qt, OpenCV, Lucide and photographs retain their own terms. See [Third-party notices](THIRD_PARTY_NOTICES.md).

