# PROJECT_STATUS

## 1. 项目目标与当前阶段
- **定位**：离线优先的跨平台 SQLite 题库记忆与刷题应用（Android / Windows / Web）。
- **当前阶段**：核心功能与 Material 3 设计系统已上线，安全基线与自动化 CI/CD 发布流水线已完成加固。

## 2. 核心结构与约定
- **入口与核心**：`lib/main.dart`、`lib/app.dart`、`lib/app_scope.dart`
- **数据层**：`lib/database/`（Native 使用 `sqflite` / `sqflite_common_ffi`，Web 使用 `sqlite3` WASM + IndexedDB）
- **服务层**：`lib/services/`（`AppStore`、`StudyService`、`ImportService`、`StatsService`、`ForgettingCurve`）
- **构建与发布**：`.github/workflows/release.yml`（仅在 `v*` 标签 / Release / `workflow_dispatch` 触发，自动产出 Android arm64 APK、Windows ZIP 与 Web 产物）
- **本地样本与密钥约定**：本地示例 `.db`/`.pdf` 统一置于 `sample_data/`（已 gitignore）；Android 签名密钥与 `key.properties` 严禁入库。

## 3. 已完成与关键决策
- 修复 Android SAF 文件名路径穿越、SQL `LIKE` 通配符未转义、移除冗余 `READ_EXTERNAL_STORAGE` 与未使用的 `google_fonts` 依赖。
- 修复 Web 端 `InMemoryFileSystem` VFS 泄漏（新增 `withDbFromBytes`），完善 `AppStore.deleteLibrary` 彻底清理本地 `.db` 文件、Web 缓存与进度记录。
- 升级 Android Gradle Wrapper 至 `9.5.0`、AGP 至 `9.1.1`，适配 Flutter 3.50.1 构建要求并成功发布 `v2026.11.28`。
- 修复 GitHub Actions CodeQL `actions/missing-workflow-permissions` 告警，新增 `.github/dependabot.yml` 与 `.gitignore`，移除入库的 `upload-keystore.jks` 追踪，启用 `android:allowBackup="false"`。
- 将 `flutter题库记忆.md`、`进度跟踪.md`、`DESIGN_LANGUAGE.md` 整合为 `docs/PROJECT_GUIDE.md` 并整理根目录。

## 4. 当前状态与待办 (Next Steps)
- **待用户操作**：由于 `android/app/upload-keystore.jks` 曾存在于历史提交中，建议立即使用 `keytool` 生成新的高强度密钥库（RSA 4096 + SHA256withRSA / PKCS12）并更新 GitHub Repository Secrets。
- **后续功能迭代**：大题库分页加载优化、TTS 语音朗读、学习进度导出（Excel/JSON）、PWA 支持。

## 5. 最近会话记录
- **2026-11-30**：修复 CodeQL 工作流权限告警、加固密钥与备份安全配置、新增 Dependabot 与 `.gitignore`、整合项目文档并清理根目录文件。
- **2026-11-28**：升级 Gradle `9.5.0` 与 AGP `9.1.1`，修复 Android CI 构建失败并成功发布 `v2026.11.28`。
- **2026-11-26**：核实并修复安全审计报告指出的 SAF 路径穿越、SQL `LIKE` 转义、Web VFS 泄漏及题库彻底删除问题，补充单元测试。
