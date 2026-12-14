# WMS 后台线程控制模块 · 服务端部署清单

> 适用前提：服务端已运行**同款 RuoYi Cloud 微服务**（Gateway / Auth / System + Nacos，jar 方式），现需把**你的 WMS 线程控制功能**补上去。
> 本清单只讲部署，不改代码。若服务端是 Linux，见第 0 步的红线。

---

## 🚦 第 0 步（必做）：确认服务端操作系统

这是整个部署的**分水岭**，决定线程启停功能能否工作：

| 服务端系统 | 结果 |
|---|---|
| **Windows Server** | 代码可直接用，跳过本步，从第 1 步继续。 |
| **Linux** | ⚠️ **当前代码的进程管理不可用**（`cmd.exe` / `taskkill` / `*.bat` 都不存在）。需先把 `JobManager` 改成 `sh` + `pkill` 的跨平台写法，否则“启动/停止”按钮点了也没反应。**先别部署，回头让我改造代码。** |
| 不确定 | 上服务器执行 `uname -a`（Linux）或看 `此电脑→属性`（Windows）确认。 |

> 云服务器（含 113.46.216.147 这类公网 IP）**大概率是 Linux**，请务必先确认。

---

## ✅ 第 1 步：数据库（最先做）

在服务端的 MySQL 上执行建表脚本（本地路径：`RuoYi-Cloud-master/.../ruoyi-modules/ruoyi-wms/sql/wms_thread_job.sql`）：

1. 新建库或选已有 WMS 库。
2. 执行该 SQL 的**建表段**，生成 `wms_thread_job`、`wms_thread_log` 两张表。
3. 若服务端库里已有这两张旧表（缺 `interval_seconds` 列），只跑升级段：
   ```sql
   ALTER TABLE wms_thread_job ADD COLUMN interval_seconds int DEFAULT NULL
     COMMENT '定时执行间隔（秒），仅 Timer 类型有效';
   ```
4. （可选）执行同目录 `reseed_jobs.sql` 初始化示例线程数据——**仅本地测试用，服务端一般不喂示例**。

> 确认服务端 WMS 微服务连的库地址，与执行 SQL 的是**同一个库**。

---

## ✅ 第 2 步：后端 WMS 模块打包

在本机（或 CI）构建 `ruoyi-wms` 微服务：

```bash
cd RuoYi-Cloud-master/RuoYi-Cloud-master
mvn clean package -pl ruoyi-modules/ruoyi-wms -am -DskipTests
```

产物：`ruoyi-modules/ruoyi-wms/target/ruoyi-wms-*.jar`（具体名看构建输出）。

> 注意：仓库根的 `start-all.bat` / `stop-all.bat` 及 `scripts/` **是本地开发一键脚本**，里面写死了本机路径（D:\Redis、D:\nacos、本地 JDK），**不要上传到服务器用**。服务器上 WMS 以独立 jar 运行。

---

## ✅ 第 3 步：上传并启动 WMS 微服务

1. 把第 2 步的 jar 传到服务器（如 `/opt/ruoyi/wms/`）。
2. **确认 Nacos 里有 WMS 服务的配置**：同款 RuoYi 的 Nacos 通常按 `ruoyi-wms-dev.yaml` 之类的 dataId 管理各模块数据源/Redis。若服务端 Nacos 还没有 WMS 的配置项，需补上（数据源、redis、nacos 地址、端口等），否则 jar 起不来。
3. **确认 Gateway 已配 `/wms/**` 路由**：同款微服务一般已含；若没有，在 Gateway 的 Nacos 路由配置里加上指向 `ruoyi-wms` 服务的路由。
4. 启动（以 Nacos 配置中心方式）：
   ```bash
   java -jar /opt/ruoyi/wms/ruoyi-wms-*.jar --spring.profiles.active=dev
   ```
5. 验证 WMS 已注册：打开 Nacos 控制台（`http://<服务器IP>:8848/nacos`）→ 服务列表里能看到 `ruoyi-wms`；或直连 `http://<服务器IP>:9205/wms/thread/jobs` 返回 JSON。

> 端口：WMS 默认 `9205`（本地 `start-all.bat` 配置），服务端以 Nacos/启动参数里的为准。

---

## ✅ 第 4 步：前端报表页构建并部署

服务端前端（即 113.46.216.147 指向的那个 Vue3 站点）需要**包含你的线程控制页**后重新构建：

1. 把本地新增的两个文件并入服务端前端源码：
   - `RuoYi-Cloud-Vue3/src/views/wms/thread/index.vue`
   - `RuoYi-Cloud-Vue3/src/api/wms/thread.js`
   - 并在前端路由/菜单里登记“多线程测试”菜单（同款 RuoYi 菜单来自后端 `sys_menu`，也可在前端 `src/router` 临时加）。
2. 构建：
   ```bash
   cd RuoYi-Cloud-Vue3
   npm install      # 仅首次或依赖变更时
   npm run build    # 产出 dist/
   ```
3. 把 `dist/` 上传并覆盖到服务端前端 hosting 目录（Nginx 静态根目录，或你们当前部署前端的位置）。
4. 刷新 `http://113.46.216.147/index`，登录后应在菜单看到“多线程测试”入口。

---

## ✅ 第 5 步：端到端验证

| 检查项 | 方法 | 期望 |
|---|---|---|
| 后端接口 | 浏览器/Postman 访问 `http://<IP>:9205/wms/thread/jobs` | 返回线程列表 JSON（200） |
| 网关路由 | 访问 `http://<IP>:8080/wms/thread/jobs` | 同上加网关转发 |
| 前端页面 | 登录后点“多线程测试” | 报表正常加载 |
| 启停真实进程 | 启动一个线程 → 服务器上看进程（Windows 任务管理器 / Linux `ps`） | 进程出现；停止后进程树消失、状态回 STOPPED |
| Nacos | 服务列表 | `ruoyi-wms` 在线 |

---

## 🔁 以后更新怎么搞（增量）

- **只改了后端**：重新 `mvn package` WMS → 传新 jar → 重启该微服务（不用动别的）。
- **只改了前端**：重新 `npm run build` → 覆盖 `dist/` → 刷新即可。
- **改了表结构**：先 `ALTER` 服务端库，再重新部署对应模块。

---

## ⚠️ 重点回顾

1. **第 0 步确认 OS**——Linux 必须先把 `JobManager` 改成跨平台（sh + pkill），否则启停功能失效。
2. **数据库先建表**，否则 WMS 启动即报 `Unknown column`。
3. **Nacos 要有 WMS 配置 + Gateway 要有 `/wms/**` 路由**，这是同款微服务接入新模块最容易漏的两处。
4. **本地 `start-all.bat` 等脚本不上传服务器**，仅用于本机开发。
