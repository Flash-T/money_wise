# Money Wise / 该花吗

AI 消费决策记账助手。它不只记录钱花到哪里，而是判断这笔钱该不该花，并给出预算、后悔风险、冲动消费和消费体检报告建议。

## 项目结构

- `server/` Spring Boot 3 后端，MySQL、JWT、DeepSeek、Ollama Qwen2.5-VL。
- `harmony/` HarmonyOS ArkTS/ArkUI 移动端工程。
- `icons/` 图标视觉参考。
- `ui界面/` UI 参考图。
- `docs/` 产品和接口说明。

## 后端启动

```powershell
Copy-Item .env.example .env
docker compose up -d mysql
cd server
mvn spring-boot:run
```

后端默认读取环境变量；本地开发也可以在 IDE run configuration 中配置 `.env` 内的值。

如果只是想先用手机快速体验功能，可以不启动 MySQL，使用 H2 本地文件库：

```powershell
cd server
mvn spring-boot:run "-Dspring-boot.run.profiles=dev"
```

手机和电脑需在同一 Wi-Fi。鸿蒙端默认服务地址已内置在 `harmony/entry/src/main/ets/common/AppConfig.ets`，用户界面不需要填写后端地址。当前本地体验默认值：

```text
http://192.168.0.34:8080/api
```

## AI 服务

- DeepSeek 用于账单分类、消费合理性、后悔风险、报告和购买决策。
- 本地 Ollama Qwen2.5-VL 用于截图交易抽取，只输出结构化交易 JSON。

默认配置：

```text
DEEPSEEK_BASE_URL=https://api.deepseek.com
DEEPSEEK_MODEL=deepseek-v4-flash
OLLAMA_BASE_URL=http://localhost:11434
QWEN_VL_MODEL=qwen2.5vl
```

## HarmonyOS

使用 DevEco Studio 打开 `harmony/`。本机可用的 hvigor 路径：

```powershell
& "E:\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" --version
```

## GitHub

目标仓库：`https://github.com/Flash-T/money_wise.git`
