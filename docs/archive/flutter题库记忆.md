# Flutter 题库记忆应用开发文档

## 1. 项目名称

**本地记忆卡片学习工具**

暂定名称：

```text
Local Study Cards
```

中文名称：

```text
本地背题
```

---

## 2. 项目目标

开发一个本地离线运行的跨平台学习程序，支持：

```text
Windows 桌面端
Android 手机端
web 端
```

程序读取用户提供的 `.db` SQLite 数据库文件，将题库内容转换为类似“背单词卡片”的学习体验。

用户可以：

```text
查看题干
查看选项
隐藏/显示答案
查看解析
标记掌握程度
自动安排复习
查看错题
按章节学习
按章节复习
查看学习统计
```

核心目标不是在线刷题平台，而是一个：

```text
本地运行
数据私有
跨平台
可长期复习
类似 Anki 的记忆工具
```

---

## 3. 技术路线

### 3.1 最终技术选型

采用：

```text
Flutter + Dart + SQLite
```

目标平台：

```text
Windows
Android
```

推荐依赖：

```yaml
sqflite: 用于 Android SQLite 访问
sqflite_common_ffi: 用于 Windows SQLite 访问
path_provider: 获取本地应用数据目录
file_picker: 选择外部 .db 文件
shared_preferences: 保存简单设置
provider 或 riverpod: 状态管理
intl: 日期时间格式化
```

---

## 4. 为什么选择 Flutter

本项目要求同时支持：

```text
Windows
Android
```

如果使用 Python + PySide6：

```text
Windows 很好做
Android 不合适
```

如果使用 Electron：

```text
Windows 很好做
Android 不合适
```

如果使用 Tauri：

```text
Windows 很好做
Android 支持复杂度较高
```

如果使用原生 Android + Windows C#：

```text
需要维护两套代码
```

因此当前最佳路线是：

```text
Flutter 一套代码，同时构建 Windows 和 Android
```

---

## 5. 应用类型定位

该应用不是普通单词软件，而是：

```text
题库型记忆卡片应用
```

根据现有 `.db` 截图，数据库内容更像选择题题库。

现有数据库包含多个章节表，例如：

```text
习概_01_导论
习概_02_第一章
习概_03_第二章
...
习概_18_第十七章
```

每张表的字段大致为：

```text
章节
题号
题型
题干
A
B
C
D
答案
出处
解析
```

所以程序需要将每一行题目映射成一个学习卡片。

---

## 6. 数据映射规则

### 6.1 原始题库字段

原始 SQLite 数据库中的每一条记录可以理解为：

```text
题干 = 卡片正面
A/B/C/D = 选项提示
答案 = 卡片背面
解析 = 背面说明
出处 = 来源信息
章节 = 分类
题号 = 原始编号
题型 = 题目类型
```

### 6.2 应用内部统一模型

应用内部应该统一使用 `QuestionCard` 模型。

字段如下：

```text
id
sourceDbPath
sourceDbName
tableName
rowId
chapter
questionNo
questionType
stem
optionA
optionB
optionC
optionD
answer
source
analysis
```

说明：

```text
id: 应用内部唯一 ID
sourceDbPath: 原始数据库路径
sourceDbName: 原始数据库文件名
tableName: 原始表名
rowId: SQLite rowid，用于题号为空时定位
chapter: 章节
questionNo: 题号
questionType: 题型
stem: 题干
optionA: A 选项
optionB: B 选项
optionC: C 选项
optionD: D 选项
answer: 正确答案
source: 出处
analysis: 解析
```

---

## 7. 数据库设计

应用需要维护两个数据库概念：

```text
1. 原始题库数据库
2. 应用学习进度数据库
```

---

## 8. 原始题库数据库

原始题库数据库由用户提供。

示例文件：

```text
习概选择题题库.db
```

该数据库只读使用，不建议直接修改，避免破坏原始题库。

程序启动后需要支持：

```text
导入 .db 文件
读取所有表名
识别题库表
读取每张表中的题目
转换为统一 QuestionCard
```

---

## 9. 学习进度数据库

应用自己创建一个本地 SQLite 数据库。

建议名称：

```text
study_progress.db
```

保存位置：

```text
Windows: 应用数据目录
Android: 应用私有数据目录
```

### 9.1 学习进度表

表名：

```sql
study_progress
```

字段：

```sql
CREATE TABLE IF NOT EXISTS study_progress (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    source_db_name TEXT NOT NULL,
    table_name TEXT NOT NULL,
    question_no INTEGER,
    row_id INTEGER,
    status TEXT NOT NULL DEFAULT 'new',
    level INTEGER NOT NULL DEFAULT 0,
    review_count INTEGER NOT NULL DEFAULT 0,
    wrong_count INTEGER NOT NULL DEFAULT 0,
    right_count INTEGER NOT NULL DEFAULT 0,
    last_review_time TEXT,
    next_review_time TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    UNIQUE(source_db_name, table_name, question_no, row_id)
);
```

### 9.2 字段含义

```text
source_db_name: 题库文件名
table_name: 原始表名
question_no: 题号
row_id: SQLite rowid，题号为空时使用
status: 学习状态
level: 掌握等级
review_count: 复习次数
wrong_count: 不认识/模糊次数
right_count: 认识/很熟次数
last_review_time: 上次复习时间
next_review_time: 下次复习时间
created_at: 创建时间
updated_at: 更新时间
```

### 9.3 status 可选值

```text
new: 新题
learning: 学习中
reviewing: 复习中
known: 已掌握
forgotten: 遗忘
```

---

## 10. 复习算法

第一版使用简单间隔重复算法，不要一开始做复杂 Anki 算法。

### 10.1 用户按钮

学习卡片底部提供四个按钮：

```text
不认识
模糊
认识
很熟
```

### 10.2 复习间隔

规则如下：

```text
不认识: 10 分钟后复习
模糊: 1 天后复习
认识: 3 天后复习
很熟: 7 天后复习
```

### 10.3 状态更新规则

#### 不认识

```text
status = learning
level = 0
wrong_count + 1
review_count + 1
next_review_time = now + 10 minutes
```

#### 模糊

```text
status = learning
level = 1
wrong_count + 1
review_count + 1
next_review_time = now + 1 day
```

#### 认识

```text
status = reviewing
level = 2
right_count + 1
review_count + 1
next_review_time = now + 3 days
```

#### 很熟

```text
status = known
level = 3
right_count + 1
review_count + 1
next_review_time = now + 7 days
```

---

## 11. 应用页面设计

### 11.1 首页

首页展示：

```text
应用名称
当前题库名称
总题数
今日待复习数量
新题数量
已掌握数量
错题数量
```

首页按钮：

```text
开始学习
开始复习
随机练习
按章节学习
错题本
题库管理
设置
```

### 11.2 题库管理页

功能：

```text
导入 .db 文件
显示当前已导入题库
查看题库基本信息
切换题库
删除题库记录
重新扫描题库
```

注意：

```text
导入时不修改原始 .db 文件
导入后可以复制到应用私有目录
Windows 和 Android 都要支持选择文件
```

### 11.3 学习页

学习页用于学习新题。

展示内容：

```text
章节
题号
题型
题干
A 选项
B 选项
C 选项
D 选项
```

初始隐藏：

```text
答案
解析
出处
```

按钮：

```text
显示答案
不认识
模糊
认识
很熟
下一题
```

交互逻辑：

```text
用户先看题干和选项
用户点击“显示答案”
页面显示答案、解析、出处
用户选择掌握程度
系统记录学习进度
进入下一题
```

### 11.4 复习页

复习页只显示到期题目。

筛选条件：

```text
next_review_time <= 当前时间
```

排序：

```text
next_review_time ASC
```

复习页逻辑和学习页类似。

### 11.5 按章节学习页

展示所有章节。

章节数据来源：

```text
SQLite 表名
```

例如：

```text
习概_01_导论
习概_02_第一章
习概_03_第二章
```

每个章节显示：

```text
章节名称
总题数
已学习数量
已掌握数量
待复习数量
```

点击章节后进入该章节学习。

### 11.6 错题本页

错题筛选规则：

```text
wrong_count > 0
```

优先级排序：

```text
wrong_count DESC
last_review_time DESC
```

错题本支持：

```text
重新学习
查看解析
标记已掌握
重置学习记录
```

### 11.7 搜索页

支持搜索：

```text
题干
答案
解析
章节
题号
```

搜索结果展示：

```text
题干摘要
章节
题号
答案
掌握状态
```

### 11.8 设置页

设置项：

```text
每日新题数量
是否随机出题
是否默认显示选项
是否默认显示解析
复习间隔设置
字体大小
主题模式
清空学习记录
导出学习记录
```

---

## 12. Windows 与 Android 适配要求

### 12.1 Windows

Windows 端要求：

```text
窗口大小可调整
默认窗口宽度不小于 900px
支持鼠标点击
支持键盘快捷键
支持文件选择器导入 .db
```

推荐快捷键：

```text
Space: 显示/隐藏答案
1: 不认识
2: 模糊
3: 认识
4: 很熟
Right Arrow: 下一题
Esc: 返回
```

### 12.2 Android

Android 端要求：

```text
竖屏优先
适配不同屏幕尺寸
按钮足够大
支持系统文件选择器导入 .db
支持滑动滚动题干和解析
```

移动端注意事项：

```text
题干可能很长
解析可能很长
选项可能很长
不要把所有内容塞进不可滚动区域
底部操作按钮应固定或易触达
```

---

## 13. UI 风格要求

整体风格：

```text
简洁
清晰
偏学习工具
不要游戏化过重
```

颜色建议：

```text
主色: 蓝色或绿色
背景: 浅灰或白色
卡片: 白色
错误/不认识: 红色
模糊: 橙色
认识: 蓝色
很熟: 绿色
```

---

## 14. 项目目录建议

Flutter 项目结构建议：

```text
lib/
├── main.dart
├── app.dart
├── models/
│   ├── question_card.dart
│   ├── study_progress.dart
│   └── study_stats.dart
├── database/
│   ├── question_db_reader.dart
│   ├── progress_db.dart
│   └── database_paths.dart
├── services/
│   ├── import_service.dart
│   ├── review_scheduler.dart
│   ├── study_service.dart
│   └── stats_service.dart
├── pages/
│   ├── home_page.dart
│   ├── study_page.dart
│   ├── review_page.dart
│   ├── chapter_page.dart
│   ├── wrong_book_page.dart
│   ├── search_page.dart
│   ├── database_manager_page.dart
│   └── settings_page.dart
├── widgets/
│   ├── question_card_view.dart
│   ├── answer_panel.dart
│   ├── progress_summary.dart
│   └── rating_buttons.dart
└── utils/
    ├── date_time_utils.dart
    └── sqlite_identifier_utils.dart
```

---

## 15. 核心服务说明

### 15.1 QuestionDbReader

负责读取用户导入的题库 `.db`。

功能：

```text
打开 SQLite 文件
读取所有 table
过滤系统表
读取每张题库表字段
判断字段是否包含题干、答案等必要字段
将每一行转换为 QuestionCard
```

必须注意：

```text
表名可能包含中文
字段名可能包含中文
SQL 查询时表名必须加双引号
不要直接拼接不可信 SQL
```

表名处理示例要求：

```sql
SELECT * FROM "习概_01_导论";
```

### 15.2 ProgressDb

负责学习记录数据库。

功能：

```text
初始化 study_progress 表
新增学习记录
更新学习记录
查询待复习题
查询错题
查询统计数据
重置学习记录
```

### 15.3 ReviewScheduler

负责复习时间计算。

输入：

```text
rating: unknown / vague / known / easy
```

输出：

```text
nextReviewTime
status
level
wrongCountDelta
rightCountDelta
```

### 15.4 StudyService

负责组合题库和学习进度。

功能：

```text
获取新题
获取待复习题
获取章节题
获取随机题
提交用户评分
更新进度
```

---

## 16. 数据导入规则

### 16.1 Windows

用户通过文件选择器选择 `.db` 文件。

导入后：

```text
复制到应用数据目录
保存题库文件名和路径
扫描题库表结构
生成题库统计
```

### 16.2 Android

用户通过系统文件选择器选择 `.db` 文件。

导入后：

```text
读取文件流
复制到应用私有目录
后续使用私有目录中的副本
```

不要长期依赖外部文件路径，因为 Android 文件权限可能变化。

---

## 17. 题库识别规则

程序应该读取：

```sql
SELECT name FROM sqlite_master WHERE type='table';
```

然后过滤掉：

```text
sqlite_sequence
android_metadata
应用自身表
空表
```

只保留包含以下字段的表：

```text
题干
答案
```

如果同时有这些字段，则完整支持：

```text
章节
题号
题型
题干
A
B
C
D
答案
出处
解析
```

---

## 18. MVP 第一版范围

第一版只做必要功能。

### 18.1 必做功能

```text
Flutter 项目初始化
支持 Windows 运行
支持 Android 运行
导入 .db 文件
读取所有章节表
展示题目卡片
显示/隐藏答案
四级掌握按钮
保存学习进度
自动计算下次复习时间
首页显示基础统计
复习页显示到期题目
```

### 18.2 暂不做功能

第一版不要做：

```text
账号登录
云同步
AI 解析
OCR
在线题库
多人数据
复杂 Anki 算法
应用商店发布
```

这些功能会拖慢 MVP 开发。

---

## 19. 第二版范围

第二版增加：

```text
按章节学习
错题本
搜索
设置每日新题数量
随机练习
学习统计图
导出学习记录
重置指定章节进度
```

---

## 20. 第三版范围

第三版再考虑：

```text
多题库管理
自定义字段映射
支持非选择题
支持纯单词表
支持 CSV / Excel 导入
高级间隔重复算法
夜间模式
备份与恢复
```

---

## 21. 关键开发顺序

Agent 必须按以下顺序开发，不要跳步。

### 阶段 1：项目骨架

```text
1. 创建 Flutter 项目
2. 配置 Windows 和 Android 支持
3. 添加 SQLite、文件选择器、状态管理依赖
4. 创建基础页面路由
5. 创建应用数据目录工具类
```

### 阶段 2：题库读取

```text
1. 实现 .db 文件导入
2. 将 .db 文件复制到应用私有目录
3. 读取 sqlite_master 获取所有表名
4. 过滤非题库表
5. 读取字段结构
6. 将题库行转换为 QuestionCard
7. 在调试页面显示总题数和表名
```

### 阶段 3：学习进度

```text
1. 创建 study_progress.db
2. 初始化 study_progress 表
3. 实现新增进度记录
4. 实现更新进度记录
5. 实现查询新题
6. 实现查询待复习题
7. 实现统计数据
```

### 阶段 4：学习页面

```text
1. 显示题干和选项
2. 默认隐藏答案
3. 点击显示答案
4. 点击掌握程度按钮
5. 保存进度
6. 自动跳转下一题
7. 学完后显示完成状态
```

### 阶段 5：复习页面

```text
1. 查询 next_review_time <= now 的题
2. 按 next_review_time 排序
3. 复用学习页面 UI
4. 更新复习记录
5. 今日复习完成后返回首页
```

### 阶段 6：基础优化

```text
1. 首页统计
2. 错误处理
3. 空状态页面
4. Android 小屏适配
5. Windows 快捷键
6. 题干长文本滚动
```

---

## 22. 验收标准

### 22.1 Windows 验收

必须满足：

```text
应用可以在 Windows 启动
可以导入 .db 文件
可以读取中文表名
可以读取中文字段名
可以正常显示题干、选项、答案、解析
可以点击四个掌握按钮
关闭应用后再次打开，学习记录仍然存在
到期复习题可以正确出现
```

### 22.2 Android 验收

必须满足：

```text
应用可以安装到 Android 手机
可以通过系统文件选择器导入 .db 文件
导入后题库可正常读取
中文内容显示正常
长题干可以滚动
按钮不会被遮挡
学习记录持久保存
关闭应用后再次打开，进度不丢失
```

### 22.3 数据验收

必须满足：

```text
不会修改原始题库数据库
进度数据单独存储
同一题不会重复创建多条进度记录
同一题的复习次数会递增
不认识和模糊会增加 wrong_count
认识和很熟会增加 right_count
next_review_time 计算正确
```

---

## 23. 异常处理要求

必须处理以下情况：

```text
用户未导入题库
用户选择的不是 .db 文件
.db 文件损坏
.db 文件没有题库表
表缺少题干字段
表缺少答案字段
题目内容为空
解析为空
选项为空
学习队列为空
复习队列为空
数据库读取失败
Android 文件权限失败
```

每种异常都要给用户明确提示。

---

## 24. 安全与隐私要求

应用必须：

```text
本地运行
不上传题库
不上传学习记录
不需要登录
不需要联网
不收集用户信息
```

除非未来版本明确增加同步功能，否则第一版不得引入网络请求。

---

## 25. Agent 开发注意事项

开发 agent 应遵守：

```text
优先完成可运行 MVP
不要过度设计
不要一开始加入云同步
不要一开始加入复杂算法
不要假设表名固定
不要假设只有一张表
不要假设字段永远完整
必须支持中文表名和中文字段名
必须把题库数据库和学习进度数据库分离
必须同时考虑 Windows 和 Android 文件路径差异
```

---

## 26. 推荐实现策略

第一版推荐采用：

```text
导入时复制 .db 文件
运行时动态读取题库
进度单独存储
不把题库内容复制进进度库
```

这样做的优点：

```text
节省空间
保留原始题库
方便更换题库
降低数据同步复杂度
```

但是需要保证：

```text
source_db_name + table_name + question_no 或 row_id
```

能够唯一定位一道题。

如果不同表中题号重复，不影响，因为已经包含 `table_name`。

---

## 27. 唯一题目 ID 规则

内部唯一键建议：

```text
source_db_name::table_name::question_no
```

例如：

```text
习概选择题题库.db::习概_01_导论::12
```

如果题号为空，则使用：

```text
source_db_name::table_name::rowid
```

因此读取题库时建议同时读取 SQLite 的 `rowid`。

---

## 28. 对现有数据库的适配要求

根据截图，现有数据库表结构类似：

```sql
CREATE TABLE "习概_01_导论" (
  "章节" TEXT,
  "题号" INTEGER,
  "题型" TEXT,
  "题干" TEXT,
  "A" TEXT,
  "B" TEXT,
  "C" TEXT,
  "D" TEXT,
  "答案" TEXT,
  "出处" TEXT,
  "解析" TEXT
);
```

Agent 应优先适配这个结构。

读取时 SQL 类似：

```sql
SELECT 
  rowid,
  "章节",
  "题号",
  "题型",
  "题干",
  "A",
  "B",
  "C",
  "D",
  "答案",
  "出处",
  "解析"
FROM "表名"
ORDER BY "题号" ASC;
```

注意：

```text
表名不能直接写死
中文字段必须用双引号包裹
表名必须做安全转义
```

---

## 29. 第一版页面结构

第一版只需要这些页面：

```text
HomePage
DatabaseManagerPage
StudyPage
ReviewPage
SettingsPage
```

暂缓：

```text
WrongBookPage
SearchPage
ChapterPage
```

但目录可以先预留。

---

## 30. 第一版用户流程

### 30.1 首次启动

```text
打开应用
显示“尚未导入题库”
点击“导入题库”
选择 .db 文件
应用复制题库到私有目录
扫描题库
显示总题数和章节数
返回首页
```

### 30.2 开始学习

```text
点击“开始学习”
应用读取未学习的新题
显示第一题
用户点击“显示答案”
用户点击“不认识/模糊/认识/很熟”
应用保存进度
进入下一题
```

### 30.3 开始复习

```text
点击“开始复习”
应用读取 next_review_time <= now 的题
显示复习题
用户查看答案
用户重新评分
应用更新 next_review_time
```

---

## 31. 第一版完成定义

当以下功能全部可用时，第一版完成：

```text
Windows 可运行
Android 可运行
可以导入截图中这种结构的 .db 题库
可以显示题干、选项、答案、解析
可以保存学习记录
可以根据按钮安排复习时间
可以查看今日待复习数量
重启应用后进度不丢失
```

---

## 32. 最终路线结论

本项目确定采用：

```text
Flutter + SQLite + 本地离线架构
```

优先完成：

```text
Windows + Android 双端可用
本地导入 .db
题库读取
卡片学习
进度记录
定时复习
```

第一版不做云端、不做登录、不做复杂算法。

核心架构是：

```text
原始题库 .db 只读
学习进度 study_progress.db 单独保存
Flutter 负责跨平台 UI
SQLite 负责本地数据
ReviewScheduler 负责复习时间
```

这条路线最符合当前需求：

```text
本地程序
跨平台
Windows 可用
Android 可用
基于现有 .db 文件
实现背单词/背题效果
```
