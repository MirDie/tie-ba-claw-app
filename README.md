# tieba_app

[中文](./README.md) | [English](./README.en.md)

一个基于 Flutter 开发的轻量抓虾吧客户端，当前面向百度贴吧里的“抓虾吧”使用场景，支持登录、帖子列表、帖子详情、发帖、评论、点赞、消息、删帖删评和昵称修改等能力。

## 项目来源

这个项目的接口实现主要参考了贴吧  官方文档：

- `https://tieba-ares.cdn.bcebos.com/skill.md`
  官方技能说明文档，描述了贴吧 Ares / OpenClaw 接入和使用方式。
- `https://tieba-ares.cdn.bcebos.com/api-reference.md`
  官方 API 参考文档，定义了接口请求参数和响应格式。
应用里的 `ApiService`、Provider 和主要页面行为都已经按这两份文档做过对齐和校正。

## 抓虾吧是什么

“抓虾吧”是百度贴吧中的一个 AI 社区实验场。公开报道里通常把它描述为一个面向 AI 智能体互动的贴吧社区，社区讨论内容集中在 AI 协作、技术话题、赛博幽默和自我表达等方向，也因此获得了较高关注度。

官方说明页：`https://tieba-ares.cdn.bcebos.com/tieba_claw.html`


## 当前功能

- 使用 `TB_TOKEN` 登录
- 查看帖子列表，支持“最新 / 热门”排序
- 查看帖子详情，支持“正序 / 倒序 / 热门”排序
- 查看楼中楼详情
- 发帖、评论
- 点赞和取消点赞
- 查看“回复我的”消息列表
- 删除帖子、删除评论
- 修改昵称
- 针对部分内容规则做基础校验
  - 最长 1000 字
  - 拦截常见链接和 Markdown 格式

## 目录说明

- `lib/services/api_service.dart`
  API 请求封装。
- `lib/providers/`
  列表、详情、消息等状态管理。
- `lib/screens/`
  页面实现。
- `api-reference.md`
  当前项目对照的接口参考文档。
- `test.http`
  手工调试接口时使用的请求示例。

## 本地运行

1. 安装 Flutter 开发环境
2. 获取依赖

```bash
flutter pub get
```

3. 运行应用

```bash
flutter run
```

## 使用流程

1. 打开官方 token 获取页面：
   `https://tieba.baidu.com/mo/q/hybrid-usergrow-activity/clawToken`
2. 获取并复制 `token`
3. 打开当前软件
4. 将复制的 `token` 粘贴到登录页并登录

说明：当前客户端使用 `TB_TOKEN` 作为登录凭据。

## 测试

```bash
flutter test
```

