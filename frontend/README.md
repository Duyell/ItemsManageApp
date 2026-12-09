# Items Manage Flutter App

## 本地运行

在 Android Studio 的 Terminal 中进入 `frontend` 目录：

```bash
flutter create . --platforms=android
flutter pub get
flutter run --dart-define=API_BASE_URL=http://服务器IP:18083/api
```

Android 模拟器访问服务器时，不能把 `localhost` 当作服务器地址；请使用服务器可访问的 IP。若后端与模拟器运行在同一台电脑，Android 模拟器可使用 `10.0.2.2`。

## 后端地址

代码默认使用：

```text
http://10.0.2.2:18083/api
```

建议每次运行时通过 `--dart-define=API_BASE_URL=...` 指定服务器地址。后端需要监听 `0.0.0.0:18083`，并确保服务器防火墙允许该端口访问。

## 页面

- 物品列表：分类筛选、低库存筛选、刷新
- 新增/编辑物品
- 入库/出库
- 库存记录

## 发布包说明

前端发布包包含完整的 `frontend` 目录和 Android 工程文件，仅排除本地缓存及构建产物：

- `.dart_tool`
- `build`
- `.idea`
- `.gradle`
- `local.properties`

发布包中的 Android Gradle Wrapper 使用华为云 Gradle 9.5.0 下载地址。解压后进入 `frontend` 执行 `flutter pub get`，不需要重新生成 Android 工程。
