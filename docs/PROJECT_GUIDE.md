# 题库记忆（Local Study Cards）项目总览文档

> 本文档整合自原设计文档（`flutter题库记忆.md`）、开发进度文档（`进度跟踪.md`）与视觉设计规范（`DESIGN_LANGUAGE.md`），并结合当前代码实现进行了对齐整理。

---

## 1. 项目定位与目标

**题库记忆（Local Study Cards）** 是一款本地离线运行的跨平台题库记忆与刷题应用，支持 **Android**、**Windows** 与 **Web** 三端。

- **核心定位**：本地运行、数据私有、跨平台、支持遗忘曲线长期复习的卡片式刷题工具。
- **核心能力**：
  - 导入用户本地 `.db` SQLite 题库文件（不破坏原始题库）；
  - 自动兼容多种中英文表/字段命名，智能识别单选与多选题；
  - 答题测验模式（题干 → 选项作答 → 提交判分 → 答案解析 → 下一题）；
  - 集成 SM-2 遗忘曲线算法，独立持久化学习进度与答题历史；
  - 支持按章节学习、错题本、全局搜索、多题库切换与首页统计看板。

---

## 2. 技术架构与目录结构

### 2.1 技术栈

| 层面 | 技术选型 | 说明 |
| :--- | :--- | :--- |
| UI 框架 | Flutter + Material 3 (Expressive) | 语义化 Token、大圆角与响应式布局 |
| 状态管理 | `ChangeNotifier`（`AppStore` + `AppScope`） | 轻量级响应式状态管理 |
| Native 数据库 | `sqflite` + `sqflite_common_ffi` | Android 使用系统 SQLite，Windows 使用 FFI |
| Web 数据库 | `sqlite3` WASM + IndexedDB | 通过 `InMemoryFileSystem` 只读加载 `.db` 字节流 |
| 平台分支 | `kIsWeb` + `Platform.isAndroid` + 条件导出 + SAF | Android 通过 `MethodChannel` 调用原生 `OpenDocument` |

### 2.2 核心目录

```text
lib/
├── main.dart                     # 入口，桌面端初始化 sqflite_common_ffi
├── app.dart                      # 根组件与 Material 3 主题配置
├── app_scope.dart                # InheritedWidget 依赖注入
├── models/                       # 数据模型（QuestionCard, StudyProgress, AnswerHistory, LibraryInfo 等）
├── database/                     # 题库读取与进度存储（Native / Web 条件实现）
├── services/                     # 业务服务（AppStore, StudyService, ImportService, StatsService, ForgettingCurve）
├── design_system/                # 视觉设计系统（tokens, motion, components, patterns）
├── pages/                        # 业务页面（首页、题库管理、学习、复习、章节、错题本、搜索、设置、统计）
├── widgets/                      # 题目卡片、选项选择器、答案解析面板等
└── utils/                        # SQL 标识符安全转义、响应式布局、日期工具
```

---

## 3. 数据库设计与数据模型

### 3.1 原始题库适配规则

应用以只读方式读取外部 `.db` 文件，通过 `QuestionDbReader` / `QuestionDbReaderWeb` 自动忽略系统表（`sqlite_*`、`android_metadata`），按表名对应章节，并对常见中英文列名进行模糊映射：

- **题干**：`题干` / `question` / `stem` / `title` 等
- **选项**：`A`~`F`（支持最多 6 个选项）
- **答案**：`答案` / `answer` / `correct` 等（当答案含多个 A–F 字母时自动识别为多选题）
- **解析**：`解析` / `explanation` / `analysis` 等
- **题号 / 出处 / 题型**：可选扩展字段

### 3.2 学习进度与答题历史（Schema V3）

进度独立保存在应用私有数据库 `study_progress.db`（Web 端存于 IndexedDB）：

- **`study_progress` 表**：记录 `question_key`（格式：`<libraryId>::<tableName>::<rowid>`，实现多题库进度隔离）、`source_db_name`、`status`（`new` / `learning` / `mastered`）、`review_count`、`wrong_count`、`right_count`、`ease_factor`、`interval`、`consecutive_correct`、`last_selected_answer`、`next_review_time` 等。
- **`answer_history` 表**：记录每次作答的 `question_key`、`selected_answer`、`is_correct`、`algorithm`、`answered_at`。
- **健壮性机制**：`StudyService._withNativeRetry` 在 `database_closed` / `sqlite_error` 时自动重连；`ProgressDb` 在 `onUpgrade` 中防御性检查并补全 V2/V3 字段。

---

## 4. 视觉设计系统（Design System）

基于 Material 3 语义化 Token 体系构建（位于 `lib/design_system/`）：

- **Color Tokens（`tokens/colors.dart`）**：基于柔和 Indigo 色系，统一使用 `primary`、`primaryContainer`、`surfaceContainerLow`、`tertiaryContainer`、`error` 等语义色，避免散乱硬编码。
- **Typography Tokens（`tokens/typography.dart`）**：以系统字体回退（`PingFang SC` / `Microsoft YaHei` / `Heiti SC` / `sans-serif`）保障离线中文排版，标题/标签采用 `letterSpacing: 2.0` 与粗体层级。
- **Radius & Spacing（`tokens/radius.dart`, `tokens/spacing.dart`）**：大圆角语言（卡片 `28dp` / `24dp`、按钮 `20dp`），统一 `4 / 8 / 12 / 16 / 20 / 24` 间距体系。
- **Components & Patterns**：标准化 `AppButton`、`AppHeader`、`AppStatCard`、`LoadingStates`、`EmptyStates`，并通过 `utils/responsive.dart` 适配手机端与桌面宽屏布局。

---

## 5. 安全与跨平台实现要点

- **Android SAF 安全隔离**：[MainActivity.kt](file:///d:/Users/0/Downloads/project/quiz-memorizer-app/android/app/src/main/kotlin/com/example/local_study_cards/MainActivity.kt) 通过 `ActivityResultContracts.OpenDocument()` 导入文件，并对 `DISPLAY_NAME` 进行文件名剥离与 `canonicalFile` 目录前缀校验，防止路径穿越；[AndroidManifest.xml](file:///d:/Users/0/Downloads/project/quiz-memorizer-app/android/app/src/main/AndroidManifest.xml) 移除了多余存储权限并设置 `android:allowBackup="false"`。
- **SQL 安全**：表名与列名通过 `quoteSqlIdentifier` 转义；`LIKE` 前缀查询对 `\`、`%`、`_` 进行显式转义并声明 `ESCAPE '\'`。
- **Web 资源管理**：`QuestionDbReaderWeb.withDbFromBytes` 在读取完成后于 `finally` 中关闭数据库并注销临时 `InMemoryFileSystem`，防止内存与 VFS 泄漏。
- **CI/CD 与签名安全**：[.github/workflows/release.yml](file:///d:/Users/0/Downloads/project/quiz-memorizer-app/.github/workflows/release.yml) 仅在 `v*` 标签 / Release / 手动触发时运行，遵循最小权限原则（顶层 `permissions: contents: read`、`persist-credentials: false`），签名密钥通过 GitHub Secrets 在构建时动态解码并在构建后立即清理，严禁将 `.jks` / `key.properties` 提交至版本库。

---

## 6. 后续规划（Roadmap）

- **性能与体验**：大题库分页加载 / 虚拟列表、TTS 语音朗读题干、学习进度导出（Excel / JSON）、导入进度条提示。
- **平台扩展**：PWA 安装支持、桌面端窗口尺寸记忆、Android 沉浸式状态栏与手势适配。
