# Items Manage 后端

这是物品库存管理系统的 Symfony 7.4 后端，使用 Doctrine ORM 和 MySQL 8。

## 功能

- 用户注册、登录、JWT 认证和退出登录
- bcrypt 密码哈希存储，不保存明文密码
- 用户物品数据隔离
- 物品新增、查询、编辑
- 入库、出库和库存记录
- 分类预设、分类建议和部分匹配

## 标准环境要求

- PHP 8.2 或更高版本
- `pdo_mysql`、`mbstring`、`openssl`、`xml` 等 PHP 扩展
- Composer 2
- MySQL 8

标准环境安装依赖：

```bash
composer install --no-dev --optimize-autoloader
```

不建议通过忽略 PHP 平台扩展检查来安装。服务器开发阶段曾因独立 PHP 未编译 `ext-iconv` 使用过临时兼容参数，但这不是正常部署方式；正式环境应安装并启用 Composer 要求的 PHP 扩展。

## 配置

复制或创建 `backend/.env.local`，至少配置：

```dotenv
DATABASE_URL="mysql://用户名:密码@127.0.0.1:3306/items_manage?serverVersion=8.0&charset=utf8mb4"
JWT_PASSPHRASE="请使用独立的随机密码"
```

生成 JWT 密钥：

```bash
php bin/console lexik:jwt:generate-keypair
```

执行数据库迁移：

```bash
php bin/console doctrine:migrations:migrate --no-interaction
```

## 启动开发服务

```bash
php -S 127.0.0.1:18083 -t public public/index.php
```

## 认证接口

```text
POST /api/auth/register
POST /api/auth/login
GET  /api/auth/me
POST /api/auth/logout
```

登录成功后，访问其他 `/api` 接口时携带：

```text
Authorization: Bearer <JWT>
```

## 发布包说明

后端发布包不包含 `vendor`、`var`、`.env.local` 和 `config/jwt/*.pem`。解压后应先按标准环境安装 Composer 依赖、配置环境变量并生成 JWT 密钥。
