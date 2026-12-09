# 物品库存管理系统开发文档

> 维护规则：本文件采用只追加方式维护。每次开发、环境变更、联调结果和决策都追加新的日期条目，不覆盖或删除历史记录。

## 1. 项目目标

构建一个由 Symfony 后端和 Flutter Android 前端组成的物品库存管理系统。后端运行在当前 Xshell 服务器，Flutter 在用户本地 Android Studio 的模拟器或真机运行，并通过真实 HTTP API 联调。

## 2. 已确认技术栈

- 后端：Symfony 7.4 LTS、Doctrine ORM、JSON REST API。
- 数据库：MySQL 8.4.11，运行在服务器 `127.0.0.1:3307`。
- PHP：用户目录独立编译的 PHP 8.3.35，不修改系统 PHP，也不影响其他开发者。
- 前端：Flutter 3.5.20、Dart（随 Flutter SDK 提供）、Android Studio。
- Flutter 网络请求：`http`。
- Flutter 状态管理：`provider`。
- 跨域：后端配置 CORS。

## 3. 环境与仓库记录

### 2026-12-08：仓库初始化与远程绑定

- 初始化 Git，默认分支设为 `main`。
- 远程仓库切换为 SSH：`git@github.com:Duyell/ItemsManageApp.git`。
- `task.md` 已提交并通过 SSH 推送到 `origin/main`。
- `work` 目录下配置了 Git 用户名 `Duyell` 和 GitHub noreply 邮箱。

### 2026-12-08：服务器环境确认

- 系统：Ubuntu 24.10，x86_64。
- 系统 PHP：8.3.11，但不作为本项目运行时。
- 系统无 Composer、Symfony CLI；Composer 后改为安装到项目 `.tools/composer`。
- 无 sudo 权限，因此不修改系统 PHP 扩展和系统服务。

### 2026-12-08：SSH 联通

- 服务器存在项目专用 SSH 密钥 `~/.ssh/id_ed25519_items_app`。
- 创建 SSH 配置，使 GitHub 使用该密钥。
- 私钥权限调整为 `600`，公钥权限调整为 `644`。
- GitHub SSH 读取测试通过，项目远程地址改为 SSH。

### 2026-12-08：MySQL 安装

- 下载并解压官方 MySQL 8.4.11 用户目录版到 `.tools/mysql`。
- 运行库 `libaio` 解压到 `.tools/runtime`，未修改系统库。
- 初始化数据目录 `.tools/mysql-data`。
- MySQL 仅监听 `127.0.0.1:3307`，避免直接暴露数据库端口。
- 本机连接测试成功，版本为 `8.4.11`。

### 2026-12-08：独立 PHP 安装

- 下载 PHP 8.3.35 源码并编译到 `.tools/php`。
- 启用并验证 `pdo_mysql`、`pdo_sqlite`、`SQLite3`、`mbstring`、`openssl`、XML、Session、Tokenizer 和 Phar。
- 实际 PDO 驱动验证结果：`mysql, sqlite`。
- 独立 PHP 命令：`.tools/php/bin/php`。
- 由于无 sudo 权限，本次独立 PHP 未启用 curl、iconv、zip 和 OPcache；当前 Symfony + Doctrine + MySQL 开发不依赖这些扩展。

## 4. 数据库设计（开发前确认版）

数据库名：`items_manage`。

### 4.1 `items` 物品表

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | 物品 ID |
| `name` | VARCHAR(100) | NOT NULL | 物品名称 |
| `category` | VARCHAR(100) | NOT NULL | 分类 |
| `unit` | VARCHAR(32) | NOT NULL | 计量单位 |
| `current_stock` | DECIMAL(18,3) | NOT NULL, DEFAULT 0 | 当前库存 |
| `low_stock_threshold` | DECIMAL(18,3) | NOT NULL, DEFAULT 0 | 低库存提醒值 |
| `created_at` | DATETIME(6) | NOT NULL | 创建时间 |
| `updated_at` | DATETIME(6) | NOT NULL | 更新时间 |

索引：`category`，以及用于低库存查询的 `current_stock`。

### 4.2 `stock_records` 出入库记录表

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | 记录 ID |
| `item_id` | BIGINT UNSIGNED | NOT NULL, FK | 对应物品 |
| `operation_type` | VARCHAR(16) | NOT NULL | `IN` 或 `OUT` |
| `quantity` | DECIMAL(18,3) | NOT NULL | 本次数量，必须大于 0 |
| `remark` | VARCHAR(500) | NULL | 操作备注 |
| `created_at` | DATETIME(6) | NOT NULL | 操作时间 |

索引：`item_id + created_at`。外键默认采用删除限制，避免误删仍有库存记录的物品。

### 4.3 库存一致性规则

- 新增物品时 `current_stock` 固定为 `0`，忽略客户端传入的初始库存。
- 入库和出库必须在同一数据库事务中完成。
- 更新库存前对物品行加锁（`SELECT ... FOR UPDATE`）。
- 数量必须大于 `0`。
- 出库数量大于当前库存时，事务回滚，不写入记录、不改变库存。
- 错误响应包含明确剩余库存，例如：`库存不足，当前剩余5件`。

## 5. 开发阶段划分

1. 完成数据库迁移和实体映射。
2. 完成 Symfony API、校验、事务和错误处理。
3. 启动服务器端后端并验证接口。
4. 创建 Flutter Android 项目并接入 API。
5. 完成物品、库存操作、记录和筛选页面。
6. 在用户 Android 模拟器或真机完成真实联调。
7. 每个阶段追加本文件记录，再提交并推送 GitHub。

## 6. 当前暂停点

数据库表设计和接口设计已形成初稿。按照用户要求，开发代码暂不开始，等待目标回顾和设计确认。

## 7. 开发阶段记录

### 2026-12-08：开始后端开发

- 用户确认设计目标，可以进入开发阶段。
- 首先创建 Symfony 7.4 后端项目骨架并安装后端依赖。
- 本阶段暂不创建 Flutter 业务页面。

### 2026-12-08：Symfony 依赖兼容处理

- Composer 创建 Symfony 7.4 骨架时检测到独立 PHP 未启用 `iconv`。
- 独立 PHP 已启用 `mbstring`，后续仅对 Composer 忽略 `ext-iconv` 平台检查，不忽略其他依赖要求。
- 该兼容处理仅作用于本项目 Composer，不修改系统 PHP。

### 2026-12-08：后端实体、迁移与接口完成

- 创建 `Item`、`StockRecord` Doctrine 实体及对应 Repository。
- 通过 Doctrine 自动生成并执行迁移 `Version20261208103840`，MySQL 数据库结构已与映射同步。
- 完成物品分页列表、新增、详情、编辑、入库、出库和库存记录查询接口。
- 入库/出库使用数据库事务；出库数量超过当前库存时返回明确错误，不写入库存记录。
- 配置开发环境 CORS，允许本地 Flutter 开发端访问。
- 后端已在服务器 `0.0.0.0:18083` 启动并完成真实 HTTP 联调：新增、库存不足拦截、入库、出库及记录查询均通过。
- 本轮暂不开发 Flutter 页面，下一阶段接入前端。

### 2026-12-09：Flutter 物品列表页

- 检查上次连接中断后的工作区，确认基础 Flutter 配置、模型和 API 服务文件已落盘，未重复覆盖。
- 新增 `frontend/lib/screens/home_page.dart`，实现物品列表加载、下拉刷新、分类筛选和低库存筛选。
- 列表页通过 `API_BASE_URL` 配置连接后端；默认 Android 模拟器地址为 `http://10.0.2.2:18083/api`。
- 由于服务器上的 Flutter SDK 安装目录不可写，无法在服务器运行标准 `flutter create`；前端源码按标准工程结构提交，待用户本地执行依赖获取和平台工程生成。

### 2026-12-09：物品新增与编辑页

- 新增 `frontend/lib/screens/item_form_page.dart`，支持创建物品和编辑物品资料。
- 表单校验物品名称、分类、单位及非负低库存提醒值；新增物品不允许客户端设置初始库存。
- 物品列表页已接入新增按钮和点击编辑，并在保存成功后自动刷新列表。

### 2026-12-09：库存操作页

- 新增 `frontend/lib/screens/stock_operation_page.dart`，实现入库/出库切换、数量和备注输入。
- 数量在前端先校验为大于 0，库存不足等业务错误继续展示后端返回的明确消息。
- 物品列表增加库存操作入口，库存操作成功后自动重新加载列表。

### 2026-12-09：库存记录页

- 新增 `frontend/lib/screens/stock_records_page.dart`，展示物品的入库/出库类型、数量、备注和时间。
- 物品列表增加历史记录入口，支持下拉刷新和后端错误重试。

### 2026-12-09：Flutter 本地运行说明

- 新增 `frontend/README.md`，说明 Android Studio 中生成 Android 平台文件、获取依赖和通过 `API_BASE_URL` 连接服务器的方式。
- 服务器 Flutter SDK 因安装目录权限限制无法执行完整的本地构建；源码提交后由用户本地 Flutter 3.5.20 执行 `flutter create . --platforms=android` 和 `flutter pub get`。

### 2026-12-09：Android Studio 联调文档

- 新增 `frontend/ANDROID_SETUP.md`，记录 Windows 本地生成 Android 工程、获取依赖、建立 SSH 转发、启动模拟器和配置 API 地址的步骤。
- 明确 Android 模拟器使用 `10.0.2.2:18083` 访问本地 PC 的 SSH 转发端口，Windows 本机测试使用 `127.0.0.1:18083`。

### 2026-12-09：统一后端中文错误提示

- 将物品校验、库存数量校验、库存不足和物品不存在等 API 错误消息统一为中文。
- 保持原有 `{message, errors}` 响应结构，前端无需修改错误处理方式。
- 用户上传的 Android/环境配置文件未修改。

### 2026-12-09：分类接口与部分匹配

- 新增 `GET /api/categories`，返回食品、办公用品、电子产品、五金、清洁用品、其他等预设分类，并合并数据库中已有的自定义分类。
- 物品列表的分类筛选改为不区分大小写的部分匹配。
- 前端分类建议将在下一步接入该接口；用户环境配置保持不变。

### 2026-12-09：前端分类预设与自动提示

- 前端保留手动输入分类，同时提供食品、办公用品、电子产品、五金、清洁用品、其他等预设分类。
- 新增/编辑物品页和列表筛选页均接入分类自动提示。
- 前端启动时读取 `/api/categories`，自动合并后端已有自定义分类；后端不可用时仍可使用内置预设。
- 分类筛选支持部分匹配，环境配置和用户上传的 Android 文件未修改。

### 2026-12-09：兼容新版 Flutter RawAutocomplete

- 为列表筛选和物品表单的 `RawAutocomplete` 补充必填的 `optionsViewBuilder`。
- 自定义建议列表显示预设/已有分类，保持选择分类和手动输入两种方式。
- 本次仅修改 Flutter 页面和开发记录，未修改用户上传的 Android/环境配置。

### 2026-12-09：修复分类建议框空输入常驻

- 分类输入为空时不再显示建议框，避免进入页面或清空输入后下拉框常驻。
- 输入文字后仍会显示匹配分类；该问题属于自动提示组件的交互逻辑，不是 Android Studio 异常。

### 2026-12-09：分类建议框点击外部关闭

- 为列表筛选和物品表单的分类输入框增加 `onTapOutside` 失焦处理。
- 点击建议框以外的空白区域时，会关闭分类建议浮层并收起键盘，恢复被遮挡内容的查看。

### 2026-12-09：用户认证后端开发进行中

- 根据新增需求开始实现注册、登录和用户身份认证；本阶段先完成后端，前端登录页面待后续接入。
- 安装 Symfony Security Bundle 和 Lexik JWT Authentication Bundle。
- 创建 `users` 用户实体，密码通过 Symfony PasswordHasher 哈希后保存，数据库不保存明文密码。
- 已创建注册、登录、当前用户接口及 JWT/Security 配置。
- JWT 密钥已生成在服务器 `backend/config/jwt/`，该目录已加入 Git 忽略，不会提交到 GitHub。
- 当前待完成：生成用户表迁移、执行数据库迁移、注册/登录接口实测，以及后续物品数据与用户的归属隔离。

### 2026-12-09：用户认证后端完成

- 生成并执行 `Version20261209083322`，创建 `users` 表。
- 完成 `POST /api/auth/register`、`POST /api/auth/login` 和 `GET /api/auth/me`。
- 注册、登录、错误密码和 Bearer JWT 访问当前用户接口均已通过真实 HTTP 测试。
- 数据库实测密码字段为 `$2y$...` bcrypt 哈希；当前独立 PHP 未编译 Argon2id，因此 Symfony `auto` 选择 bcrypt，仍为不可逆单向哈希。
- 当前测试账号为 `auth-test@example.com`，仅用于开发联调。
- 下一步先给 `items` 增加用户归属和接口权限过滤，再开发 Flutter 登录/注册页面。

### 2026-12-09：物品用户归属与登出接口完成

- `items` 新增 `user_id` 非空外键，现有测试物品已回填到开发测试用户。
- 物品列表、详情、编辑、入库、出库、库存记录和分类查询均按当前 JWT 用户过滤。
- 新增 `POST /api/auth/logout`，客户端登出时应清除本地 JWT。
- 验证通过：未登录访问物品返回 401；第二个用户注册登录后看不到第一个用户的物品；登出接口返回成功。
- 当前 JWT 采用无状态模式，后端不维护令牌黑名单；后续如需立即吊销令牌，再增加刷新令牌/黑名单机制。
- 后端认证与数据隔离已完成，下一阶段开发 Flutter 注册、登录、Token 保存/清除和登录后页面接入。

### 2026-12-09：Flutter 认证基础接入

- 新增登录/注册页面，支持邮箱密码登录和注册切换。
- 使用 `shared_preferences` 保存 JWT，应用启动时调用 `/api/auth/me` 恢复登录状态。
- 受保护 API 请求自动携带 `Authorization: Bearer <token>`。
- 首页增加退出登录入口，调用后端登出接口并清除本地 Token。
- 当前 Android/环境配置文件未修改。

### 2026-12-09：前后端发布包

- 分别生成 `releases/items-manage-frontend-20261209.zip` 和 `releases/items-manage-backend-20261209.zip`。
- 前端发布包仅包含 Git 已跟踪源码和 Android 工程；打包副本中的 Gradle Wrapper `distributionUrl` 指向华为云 `gradle-9.5.0-all.zip`，未修改工作区原配置。
- 前端包排除 `.dart_tool`、`build`、`.idea`、`.gradle` 等本地缓存和构建产物。
- 后端包排除 `vendor`、`var`、`.env.local`、`config/jwt/*.pem` 等依赖缓存、运行数据和敏感配置；保留 `composer.json`、`composer.lock`，部署时重新执行 Composer 安装。
- 发布压缩包保存在服务器工作区 `releases/`，不提交到 GitHub，避免二进制包污染源码版本库。

### 2026-12-09：发布包完整性复核

- 复核发现当前服务器工作区的 `frontend/android` 仅包含部分 Android 文件，缺少 Flutter 标准工程的 Activity、资源和 Gradle Wrapper 脚本/二进制。
- 因此不能把当前目录压缩包标记为“解压即构建”的完整前端包；待本地执行 `flutter create . --platforms=android` 并提交完整 Android 工程后，再按仅排除 `.dart_tool`、`build`、`.idea`、`.gradle`、`local.properties` 的规则重新打包。
- 后端已补充 `backend/README.md`，说明标准 Composer 安装、环境配置、JWT 密钥和发布包内容；不把 `--ignore-platform-req=ext-iconv` 作为正常安装方式。

