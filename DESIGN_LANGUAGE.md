# Flutter 设计语言（Design Language）

## 1. 设计目标与产品气质

界面风格可概括为：

- **Material 3 驱动**：核心组件与视觉 token 依赖 `Theme.of(context).colorScheme` 与 `textTheme`
- **音乐产品语义**：以“当前播放/歌词/AI 分析”为中心，强调内容沉浸与节奏感反馈
- **柔和颜色主调**：在组件注释与实际配色引用中，主视觉偏柔和色系，低饱和度（primary / primaryContainer）
- **轻动效、强反馈**：使用弹性曲线、脉冲、旋转、震动（haptics）强化“分析中/处理中”的状态可感知性
- **响应式优先**：通过 `utils/responsive.dart` 与自适应导航，将移动端与大屏布局统一在同一设计语言下

---

## 2. 设计 Token 体系

> 本项目主要使用 Flutter Material 主题 token，而非大量硬编码颜色。

### 2.1 Color Tokens（语义色）

代码中高频使用：

- `colorScheme.primary`
- `colorScheme.onPrimary`
- `colorScheme.primaryContainer`
- `colorScheme.onPrimaryContainer`
- `colorScheme.surfaceContainerLow`
- `colorScheme.tertiaryContainer`
- `colorScheme.onSurface`
- `colorScheme.error`

#### 设计语义映射（建议归档为规范）

- **Primary**：品牌主色、关键图标、标题强调
- **Primary Container**：弱强调背景（按钮底、未选中态衬底）
- **Surface Container Low**：信息卡片背景层
- **Tertiary Container**：分隔/次级块面（例如 stats 分隔区）
- **On Surface（低透明）**：空状态图标、弱提示文本
- **Error**：错误文本与异常状态

### 2.2 Typography Tokens

目前以 `textTheme` 为主，并按语义做局部重写：

- `headlineMedium`：数值型重点信息（如统计值）
- `titleMedium`：空状态标题、中层级标题
- `bodyMedium` / `bodySmall`：正文与说明
- `labelMedium`：标签型文本（如 “Last Play”）

局部风格特征：

- 标题/标签经常带 **letterSpacing: 2.0**
- 强调文本常使用 `fontWeight.bold`
- 同色系中通过 alpha（如 `withValues(alpha: 0.6)`）形成层级

### 2.3 Shape / Radius Tokens

项目存在明显“圆角偏大”的视觉倾向：

- 卡片圆角：`16 ~ 24`
- 按钮与容器圆角：可配置（`MyButton.radius`）
- 分隔/胶囊区块：`18` 左右

可抽象为：

- `radius-sm = 8`
- `radius-md = 16`
- `radius-lg = 24`

### 2.4 Spacing Tokens（从实现反推）

高频间距：

- 4 / 8 / 12 / 16 / 20 / 24
- 典型组合：`horizontal 20 + vertical 16`（信息卡）
- Header 中图标与文案：`8`
- 段间距：`12` 或 `16`

---

## 3. 组件语言（Component Language）

## 3.1 基础组件风格

### MyButton（`lib/widgets/materialui.dart`）

- 视觉：容器按钮 + 图标
- 背景：`primaryContainer`
- 前景：`onPrimaryContainer`
- 设计意图：将功能按钮统一到“低对比但可识别”的可点击块

### IconHeader

- 左 icon + 右文案
- 颜色统一 `primary`
- 字距偏大（2.0）
- 常用于分区标题（如搜索结果页头）

### HeaderAndFooter

- 双行同色标题（主副文案）
- 字号均较大（22）
- 适合“概念型标题”而非信息密集场景

### Ratings（SegmentedButton）

- 3 段情绪化图标评分（负面/中性/热爱）
- 符合“音乐感受打分”语义
- 支持空选，降低操作压力

---

## 3.2 信息呈现组件

### StatsCard（`lib/widgets/stats_card.dart`）

视觉结构：

- 左：首条记录信息（文本+大数字）
- 中：趋势 icon 容器（浅底）
- 右：最新状态 icon 容器（深底）+ 时间信息

语言特征：

- 圆角大、块面柔和
- 通过背景层级而非边框表达区分
- 数字作为视觉焦点（headline + bold）

---

## 3.3 导航与分页提示

### SimplePageIndicator（`lib/widgets/mdtab.dart`）

- 点状分页指示器（选中=primary，未选中=primaryContainer）
- 当前页图标 + 标题联动展示
- 设计语义：弱 tab + 强上下文提示（更轻量于传统 TabBar）

---

## 3.4 内容区块模式

### SearchSection / LibrarySection

共性：

- 页头包含返回或分区 icon header
- 列表内容以 `CustomScrollView + Sliver` 组织
- 空状态有统一 icon + 文案结构
- 错误直接使用 `colorScheme.error`
- 加载使用线性进度条（简单直接）

设计倾向：

- 结构优先、装饰克制
- 在数据密度高场景中保持“可扫描性”

---

## 4. 交互与动效语言（Motion & Feedback）

## 4.1 动效模式

在 `notes.dart`、`lyrics_analysis_page.dart`、`song_info_result_page.dart`、`ai_chat_sheet.dart` 中可见统一模式：

- **Pulse**（脉冲）
- **Rotation**（轻旋转）
- **Shimmer/Bounce**（状态强化）
- 时长集中在 `1200 ~ 2000ms`
- 曲线偏 `Curves.elasticInOut`

设计语义：

- AI 分析/生成场景采用“有生命感”的加载反馈
- 避免纯静态 spinner 导致“无进度感”

## 4.2 触觉反馈（Haptics）

- 处理中周期性触发 `mediumImpact` / `lightImpact`
- 节奏式触感与动效同步，增强状态确认感

> 注意建议：触觉反馈应提供设置开关，并在长时任务中控制频率，避免打扰。

---

## 5. 响应式与布局系统

项目广泛依赖 `utils/responsive.dart` 提供：

- 自适应列数（如 `adaptiveColumns`）
- 不同页面类型的布局参数（如 browse 场景）
- 二级页面展示模式（sideSheet / centerDialog 等）

设计价值：

- 同一组件在手机、平板、大屏保持语义一致
- 将“导航形态”与“内容组件”解耦（更易维护）

---

## 6. 文案与本地化语言（Content Language）

- 全局使用 `AppLocalizations`，支持多语言语义一致
- AI 加载文案支持“静态 + 动态随机”组合
- 动态文案会注入歌曲名/艺人名，提高拟人感与上下文相关性

建议规范化：

- 建立“加载文案语气库”：探索型 / 分析型 / 幽默型
- 区分系统消息与创意文案，避免误导用户理解真实进度

---

## 7. 可访问性（A11y）现状与建议

已具备：

- 颜色语义化 token（便于主题切换）
- 可读性较好的字号层级

建议补充：

1. 为关键 IconButton 补充一致的 `tooltip/semanticLabel`
2. 检查 `primary` 与容器背景对比度（尤其浅紫组合）
3. 动效提供“减少动画”适配（跟随系统或应用设置）
4. 对 loading 状态提供屏幕阅读器可读文本更新

---

## 8. 一致性评估（当前结论）

### 强一致项

- 使用 Material 语义色而非散乱硬编码
- 圆角、间距、文本层级总体统一
- AI 场景中的动效/反馈语言具有连续性
- 各业务区块遵循类似“Header + 内容 + 状态反馈”结构

### 待收敛项

- 部分组件仍存在直接 `TextStyle(...)`，可进一步 token 化
- 动效参数在不同页面略有分散，可沉淀为统一 motion spec
- 某些组件命名（如 `materialui.dart`）偏泛，可按 design system 分层

---

## 9. 推荐沉淀为正式 Design System 的结构

建议在 `lib/design_system/` 下形成以下模块：

- `tokens/colors.dart`
- `tokens/typography.dart`
- `tokens/radius.dart`
- `tokens/spacing.dart`
- `motion/motion_tokens.dart`
- `components/app_button.dart`
- `components/app_header.dart`
- `components/app_stat_card.dart`
- `patterns/loading_states.dart`
- `patterns/empty_states.dart`

并配套文档：

- `docs/design-language.md`
- `docs/component-usage.md`
- `docs/motion-guidelines.md`

---

## 10. 一句话总结

Spotoolfy 的设计语言是一个以 **Material 3 语义 token + 柔和视觉 + AI 状态动效反馈 + 响应式布局** 为核心的音乐产品界面体系：  
它重视“内容可读性”和“状态可感知性”，并已具备进一步演进为完整 Design System 的良好基础。