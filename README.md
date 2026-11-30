# 题库记忆 (Local Study Cards)

离线优先的跨平台 SQLite 题库记忆与刷题应用（支持 **Android**、**Windows** 与 **Web**）。

## 核心特性

- **本地导入 `.db` 题库**：支持 Android 原生 SAF、Windows 文件选择与 Web 端字节流导入，只读解析不修改原文件。
- **智能字段与题型适配**：自动匹配常见中英文列名（题干、选项 A–F、答案、解析、章节等），自动识别单选与多选题。
- **遗忘曲线复习（SM-2）**：记录每次答题历史与掌握度，自动计算下一次复习时间，支持多题库进度完全隔离。
- **学习工具集**：章节练习、错题本、全局搜索、统计看板、Material 3 响应式界面（支持浅色/深色主题）。

## 快速开始

```powershell
# 安装依赖
flutter pub get

# 静态分析与自动化测试
flutter analyze
flutter test

# 本地运行
flutter run -d windows
flutter run -d edge
```

### 发布构建

```powershell
flutter build apk --release --target-platform android-arm64 --split-per-abi
flutter build windows --release
flutter build web --release
```

## 文档

- 完整项目架构、数据库设计、设计系统与安全说明见 [docs/PROJECT_GUIDE.md](docs/PROJECT_GUIDE.md)
- 项目当前状态与演进记录见 [PROJECT_STATUS.md](PROJECT_STATUS.md)
- 历史原始文档归档于 `docs/archive/`
