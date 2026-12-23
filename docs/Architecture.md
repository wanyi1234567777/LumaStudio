# 工作台架构

- src/studio/main.cpp 启动 Qt Quick，注册图像提供器与工作台后端。qml/studio/Studio.qml 管理文档、命令与保存路径。Workbench.qml 和 LayerCanvas.qml 处理画布交互。GLSL 由 qsb 编译后与资源一起嵌入。
- src/algorithms 下的图像算子负责调整、检测、分割、蒙版与局部修复。交互抠图采用 GrabCut，细化结合局部笔迹、颜色和几何约束。复杂头发、透明材质和低对比边缘需要人工判断。
- Pipeline.h 协调后台工作、版本和缓存。Render.h 与 Layers.h 执行图层合成、蒙版和关联补丁变换。预览与最终写出分开，工程使用 Project.h 校验嵌入素材、命令与历史游标。
- 历史最多 64 步、48 层，历史检查点上限为 12 项和 128 MiB。图像、临时矩阵、GPU 纹理与异步任务另占内存。精细修边局部源限制为 1600 万像素。
- tests 覆盖数值、回放、图层与生命周期。Studio.input 等测试使用显式测试参数。LUMA_CAPTURE、LUMA_SHOTS 与 LUMA_TRACE 仅用于隔离的诊断会话。
