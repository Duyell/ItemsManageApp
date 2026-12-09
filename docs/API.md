# 物品库存管理系统接口文档

## 1. 基本约定

- 协议：HTTP/HTTPS。
- 基础地址：开发阶段由服务器实际可访问地址确定，例如 `http://SERVER_IP:8000`。
- 数据格式：JSON。
- 字符编码：UTF-8。
- API 路径前缀：`/api`。
- 时间格式：ISO 8601，例如 `2026-12-08T10:30:00+00:00`。
- 数量使用十进制定点数；Flutter 端以字符串或 `double` 传输，后端统一校验并转换。

## 2. 统一响应格式

成功响应直接返回资源或资源数组；失败响应统一为：

```json
{
  "message": "库存不足，当前剩余5件",
  "errors": {}
}
```

常用状态码：

- `200 OK`：查询或更新成功。
- `201 Created`：创建成功。
- `400 Bad Request`：JSON 或参数格式错误。
- `404 Not Found`：物品不存在。
- `422 Unprocessable Entity`：业务校验失败。
- `500 Internal Server Error`：服务器内部错误。

## 3. 物品接口

### 3.1 查询物品列表

```text
GET /api/items
```

可选查询参数：

| 参数 | 类型 | 说明 |
|---|---|---|
| `category` | string | 按分类精确筛选 |
| `low_stock` | `1`/`0` | `1` 仅返回 `current_stock < low_stock_threshold` |
| `page` | integer | 页码，默认 1 |
| `limit` | integer | 每页数量，默认 20 |

响应示例：

```json
{
  "items": [
    {
      "id": 1,
      "name": "矿泉水",
      "category": "饮料",
      "unit": "瓶",
      "current_stock": "5.000",
      "low_stock_threshold": "10.000",
      "is_low_stock": true,
      "created_at": "2026-12-08T10:00:00+00:00",
      "updated_at": "2026-12-08T10:00:00+00:00"
    }
  ],
  "page": 1,
  "limit": 20,
  "total": 1
}
```

### 3.2 创建物品

```text
POST /api/items
Content-Type: application/json
```

请求体：

```json
{
  "name": "矿泉水",
  "category": "饮料",
  "unit": "瓶",
  "low_stock_threshold": 10
}
```

创建时 `current_stock` 不接受客户端设置，后端固定为 `0`。

### 3.3 查询单个物品

```text
GET /api/items/{id}
```

### 3.4 编辑物品

```text
PUT /api/items/{id}
Content-Type: application/json
```

请求体：

```json
{
  "name": "矿泉水",
  "category": "饮料",
  "unit": "瓶",
  "low_stock_threshold": 8
}
```

编辑物品资料不直接修改 `current_stock`；库存只能通过入库和出库接口变化。

## 4. 库存操作接口

### 4.1 入库

```text
POST /api/items/{id}/stock-in
Content-Type: application/json
```

请求体：

```json
{
  "quantity": 20,
  "remark": "采购入库"
}
```

响应示例：

```json
{
  "item": {
    "id": 1,
    "current_stock": "25.000"
  },
  "record": {
    "id": 1,
    "operation_type": "IN",
    "quantity": "20.000",
    "remark": "采购入库",
    "created_at": "2026-12-08T10:30:00+00:00"
  }
}
```

### 4.2 出库

```text
POST /api/items/{id}/stock-out
Content-Type: application/json
```

请求体：

```json
{
  "quantity": 5,
  "remark": "领用出库"
}
```

库存不足时返回 `422`，并且库存和记录均不改变：

```json
{
  "message": "库存不足，当前剩余5件",
  "errors": {
    "quantity": ["出库数量不能超过当前库存"]
  }
}
```

数量为 `0` 或负数时返回 `422`：

```json
{
  "message": "数量必须大于0",
  "errors": {
    "quantity": ["数量必须大于0"]
  }
}
```

## 5. 出入库记录接口

### 5.1 查询物品出入库记录

```text
GET /api/items/{id}/stock-records
```

响应示例：

```json
{
  "records": [
    {
      "id": 1,
      "operation_type": "IN",
      "quantity": "20.000",
      "created_at": "2026-12-08T10:30:00+00:00",
      "remark": "采购入库"
    }
  ],
  "page": 1,
  "limit": 20,
  "total": 1
}
```

## 6. 事务和错误保证

- 入库/出库接口必须使用数据库事务。
- 出库校验失败不得更新 `items.current_stock`。
- 出库校验失败不得新增 `stock_records`。
- 并发出库时以后端行锁后的最新库存为准。
- Flutter 端应直接展示后端返回的 `message`，不能仅显示通用错误。

## 7. 已实现接口补充说明（2026-12-08）

当前 Symfony 实现使用以下路径：

- `GET /api/items`：支持 `page`、`pageSize`、`category`、`lowStock` 查询参数。
- `POST /api/items`：创建物品，库存固定从 `0.000` 开始。
- `GET /api/items/{id}`、`PUT /api/items/{id}`：详情和编辑。
- `POST /api/items/{id}/stock-in`、`POST /api/items/{id}/stock-out`：库存变更，请求字段为 `quantity`、可选 `remark`。
- `GET /api/items/{id}/records`：查询该物品库存记录。

实际响应字段采用 camelCase，例如 `currentStock`、`lowStockThreshold`、`operationType`；错误响应格式为 `{message, errors}`。

## 8. 分类接口与筛选规则

- `GET /api/categories`：返回预设分类和数据库中已经使用过的自定义分类。
- `GET /api/items?category=办公`：分类筛选改为不区分大小写的部分匹配，例如可以匹配“办公用品”。

## 9. 用户认证接口（2026-12-09）

- `POST /api/auth/register`：请求 `{email, password}`，邮箱必须有效，密码至少 8 位。
- `POST /api/auth/login`：请求 `{email, password}`，成功返回 `{token, user}`。
- `GET /api/auth/me`：请求头携带 `Authorization: Bearer <token>`，返回当前用户。
- `POST /api/auth/logout`：请求头携带 Bearer Token，返回退出成功消息；Flutter 端同时删除本地 Token。

密码使用 Symfony PasswordHasher 进行单向哈希后保存，当前服务器 PHP 构建支持 bcrypt（数据库中保存 `$2y$...` 哈希），不保存明文，也不存在可逆解密过程。除注册和登录外，`/api` 接口需要 JWT。

所有物品接口均按 JWT 当前用户过滤，用户只能查看和操作自己的物品。当前 JWT 为无状态令牌，后端登出接口不保存令牌黑名单，客户端删除 Token 后完成登出；令牌自然过期前不能再被客户端使用。

