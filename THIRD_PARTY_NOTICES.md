# Luma Studio · Third-party notices

The MIT license covers original Luma Studio code, shaders and documentation only. The Luma mark identifies this project. No rights in other authors’ work or marks are implied.

## Qt 6.8.3

This application dynamically uses Qt under LGPL v3. © The Qt Company Ltd. and other contributors. See licenses/LGPL-3.0-only.txt and licenses/GPL-3.0-only.txt. You may replace the Qt DLLs, QML imports and plugins with compatible modified versions and reverse engineer the application to debug those modifications. No signature check or online activation is required. Keep the directory layout and ABI, or rebuild using docs/BuildGuide.md.

Qt Base supplies Core, Gui, Network, OpenGL, platform support, formats and concurrency facilities. Qt Declarative supplies QML, Quick, Controls 2, Layouts, dialogs and effects. Qt SVG supplies SVG support. Shader Tools is used during the build to compile the project's GLSL to QSB. No Qt SDK tools are distributed as runtime programs. See [Qt module licensing](https://doc.qt.io/qt-6.8/licensing.html). Additional upstream notices are collected in licenses/qt*-notices.txt, including optional source components.

Complete corresponding library sources are supplied alongside the binaries as three unmodified archives at [the beta release](https://github.com/wanyi1234567777/LumaStudio/releases/tag/v1.0.0-beta.1). The upstream mirror is [Qt 6.8.3 submodules](https://download.qt.io/archive/qt/6.8/6.8.3/submodules/). Use qtbase, qtdeclarative and qtsvg with suffix -everywhere-src-6.8.3.tar.xz. Build each in that order with MSVC x64, CMake and Ninja using the included build instructions and a shared release configuration. The project uses the official MSVC 2022 x64 builds.

## Other components

- [OpenCV 4.12.0](https://github.com/opencv/opencv/tree/4.12.0), Apache 2.0. See licenses/OpenCV.txt and opencv-notices.txt for bundled library notices. Uses the Windows world DLL including core, imgproc, imgcodecs and photo. Intel IPP 2022.1.0 notices and redistribution terms are in licenses/Intel. No separate FFmpeg DLL is distributed.
- [Lucide Static 1.94.0](https://lucide.dev/license) icons retain the ISC and MIT terms in licenses/Lucide-LICENSE.txt.
- Microsoft Visual C++ runtime DLLs © Microsoft Corporation. Distributed unmodified under the applicable [Visual Studio redist terms](https://learn.microsoft.com/en-us/visualstudio/releases/2026/redistribution). Windows provides system fonts including Microsoft YaHei UI and Segoe UI. No font files are shipped.
- NSIS installer, zlib compression. See licenses/NSIS.txt for the upstream terms.

## Photographs and demonstrations

Embedded lake photographs are used under the [Unsplash License](https://unsplash.com/license). They are not MIT-licensed or supplied as a competing stock library.

| File | Photographer and source |
| --- | --- |
| Moraine.jpg | [@teerapat213](https://unsplash.com/photos/_xN3UsHVnJM) |
| thumb2.jpg | [Micah & Sammie Chaffin](https://unsplash.com/photos/zWTmywY3nyg) |
| thumb4.jpg | [Mario Häfliger](https://unsplash.com/photos/rC_OGyfQ5MU) |
| thumb0.jpg | [Intricate Explorer](https://unsplash.com/photos/gjI-YoxuFys) |
| thumb6.jpg | [Cora Leach](https://unsplash.com/photos/PgvvNyuCIrE) |

Coffee at Pikolo Espresso Bar by Rachel Michetti, CC0 via [scikit-image](https://scikit-image.org/docs/stable/api/skimage.data.html#skimage.data.coffee). Tablecloth generated locally by scripts/table7.py. Application captures and comparisons use these inputs and the embedded landscapes. All before/after images were rendered by Luma Studio. The website includes scaled and cropped views.

