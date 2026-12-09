# Android Studio 前端运行与联调说明

本文说明如何在 Windows 本地使用 Android Studio 启动 Flutter 前端，并通过 SSH 转发访问服务器上的 Symfony 后端。

## 1. 进入前端目录

在 PowerShell 或 CMD 中执行：

```bat
cd C:\Users\53473\ItemsManageApp\frontend
```

请按实际仓库路径替换上面的目录。

## 2. 生成 Android 平台工程

服务器源码包含 Flutter 业务代码，但 Android 平台目录需要在本地生成：

```bat
flutter create . --platforms=android
```

该命令会生成 Android Studio 所需的 `android` 目录，不会删除现有 `lib` 代码。

然后获取依赖：

```bat
flutter pub get
```

## 3. 建立 SSH 转发

在本地 PC 执行，并保持窗口运行：

```bat
ssh -N -T -o ExitOnForwardFailure=yes -o ServerAliveInterval=60 -L 127.0.0.1:18083:127.0.0.1:18083 用户名@192.168.0.101
```

另开一个终端验证：

```bat
curl http://127.0.0.1:18083/api/items
```

返回 JSON 即表示 SSH 转发和后端接口正常。

## 4. 启动模拟器

在 Android Studio 的 Device Manager 中启动 Android 模拟器，然后检查：

```bat
flutter devices
```

## 5. 运行 Flutter 应用

Android 模拟器访问宿主机端口时使用 `10.0.2.2`：

```bat
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:18083/api
```

也可以在 Android Studio 中打开 `frontend` 目录，选择模拟器，在 Run Configuration 的 Additional run args 中填写：

```text
--dart-define=API_BASE_URL=http://10.0.2.2:18083/api
```

然后点击运行按钮。

## 6. 地址区别

| 场景 | API 地址 |
|---|---|
| Windows 本地 curl | `http://127.0.0.1:18083/api` |
| Android 模拟器 | `http://10.0.2.2:18083/api` |

不要在 Android 模拟器中使用 `127.0.0.1`，它指向模拟器自身。

## 7. 常见问题

### Flutter 命令不可用

执行 `flutter doctor -v`，确认 Flutter、Android SDK 和许可证配置正常。

### curl 可以访问但 App 无法访问

确认使用了 `http://10.0.2.2:18083/api`，并且 SSH 转发窗口仍在运行。

### 本地端口被占用

可以改用本地 18084 端口：

```bat
ssh -N -T -L 18084:127.0.0.1:18083 用户名@192.168.0.101
```

此时 Flutter 地址改为：

```text
http://10.0.2.2:18084/api
```

### 后端停止

SSH 转发不会自动启动后端，服务器端必须保持 MySQL 和 Symfony 后端进程运行。
