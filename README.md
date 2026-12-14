# WMS 智慧仓储管理系统

仓储管理系统前后端 + WCS 线程调度框架，基于 RuoYi-Cloud 微服务架构二次开发。

## 技术栈
- **后端**：Spring Boot 3 / RuoYi-Cloud 微服务 / MyBatis-Plus / Java
- **前端**：Vue3
- **WCS 线程框架**：.NET 9（C#），14 线程按名启停 + HTTP 控制接口
- **数据库**：MySQL / Redis

## 核心难点
1. **软硬件协调建表**：设计线程任务表 / 状态对账表 / 事件日志表，Java ↔ C# 两侧经 HTTP 协同，统一事件编号支撑跨语言联调
2. **后台线程控制引擎**：常驻 + 定时双模式，进程树启停、状态对账与孤儿进程治理；完成 8 个服务全链路验证
3. **.NET 9 WCS 线程框架**：14 线程按名启停，HTTP 控制接口，零 CDN 依赖的线程管理报表页

## 目录结构
- `WcsThreadFramework/` — .NET 9 WCS 线程框架
- `wms-module/` — RuoYi-Cloud 业务模块
- `WmsThreadTester*/` — 线程控制测试端（Web / WinForms）
- `scripts/` — 部署与启动脚本
- 根目录 — 数据库设计说明书、表字段清单、使用说明

> 注：配置项中的密码已替换为占位符。RuoYi-Cloud 基础框架为开源项目，本仓库仅包含二次开发业务代码与自研线程框架。
