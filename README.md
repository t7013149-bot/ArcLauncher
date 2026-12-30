# ArcLauncher

扇形 (ARC) 快捷启动器，iOS 15–17，rootless / roothide。屏幕下角划出多层扇形 App 菜单，手指滑到图标上松手即打开。只做启动，不含分屏，独立实现。

## 功能
- 触发：左下 / 右下 / 双侧，扇形或矩形区域，半径与 X/Y 偏移可调
- 扇形：起始角度、扇形角度、第一层半径、层间距、图标大小、元素间距
- 外观：渐变背景、圆形背景（透明度/颜色）、裁剪成圆形、圆形中心裁剪、选中颜色、悬停大图预览
- 反馈：震动开关与强度
- App：在设置里添加、删除、拖动排序
- 调试模式：显示触发区域并输出日志；配置备份 / 恢复 / 还原；一键注销

## 配置文件
- rootless：`/var/jb/var/mobile/Library/Preferences/com.ttbo773.arclauncher.plist`（`ROOT_PATH_NS`）
- roothide：`jbroot(@"/var/mobile/Library/Preferences/com.ttbo773.arclauncher.plist")`
- 不写系统原生偏好目录，写入失败直接报错

## 手机上编译
1. 仓库 → Actions → build → Run workflow（推送代码也会自动编译）
2. 运行完点进去，底部 Artifacts 下载 `ArcLauncher-roothide` 或 `ArcLauncher-rootless`
3. 解压得到 .deb，用 Sileo / Filza 安装后注销

## 已知限制 / 待真机验证
- 横屏 App 下触发区域按竖屏坐标计算
- 锁屏时不触发
- 编译通过不等于设备兼容，需真机测试
