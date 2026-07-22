# fund_x

# Fund X

基金实时估值与自选管理应用。数据来自公开行情源，仅供参考，不构成投资建议。本项目参考自[https://github.com/hzm0321/real-time-fund]([https://](https://github.com/hzm0321/real-time-fund))

## Getting Started

## 功能

This project is a starting point for a Flutter application.

- **自选管理**：本地分组收藏，持仓编辑，大盘指数滚动
- **基金详情**：实时估值、净值走势、持仓分布、相关资讯
- **每日复盘**：持仓盈亏汇总与柱状图
- **AI 助手**：接入 DeepSeek，基于自选组合给出分析建议
- **多源行情**：东方财富 / 新浪 / 基金估值网 / 腾讯指数等
- **个性化**：多皮肤、涨跌色（A 股 / 美股习惯）
  A few resources to get you started if this is your first Flutter project:

## 技术栈


| 类别 | 选型 |
|------|------|
| 框架 | Flutter (Dart 3.11+) |
| 状态管理 | Riverpod |
| 网络 | Dio |
| 本地存储 | sqflite |
| 图表 | fl_chart |

目录大致为：`lib/app`（主题与偏好）、`lib/biz`（业务页面）、`lib/data`（多源 client → mapper → repository）、`lib/common`（模型与通用组件）。

## 快速开始

```bash
flutter pub get
flutter run
```

## 联系作者

mcry416@outlook.com

## 安装使用

iOS(TestFlight,需要申请加入):
`https://testflight.apple.com/join/sAGuYnhs`

Android（md5: 2fd816b09de51e0435cc163b14c2ba48）:
通过网盘分享的文件：app-release.apk
链接: https://pan.baidu.com/s/1viR0JIxeAN41mv8cqdrUig 提取码: 0000 复制这段内容后打开百度网盘手机App，操作更方便哦

## 说明

- 支持 Android / iOS
- iOS TestFlight 打包脚本：`scripts/build_ios_testflight.sh`
  
