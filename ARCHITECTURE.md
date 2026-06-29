# Crisp对话数据导出系统 - 架构设计文档

## 1. 系统架构图

```
┌──────────────────────────────────────────────────────────────────┐
│                        用户浏览器                                  │
│                    http://localhost:5173                          │
└────────────────────┬─────────────────────────────────────────────┘
                     │
                     │ HTTP/JSON
                     │
┌────────────────────▼─────────────────────────────────────────────┐
│                     前端层 (React + Vite)                         │
├───────────────────────────────────────────────────────────────────┤
│  Components:                                                      │
│    ├── ConversationPool.jsx (主页面)                             │
│    │   ├── 统计卡片 (24h/48h结单率、回访率)                       │
│    │   ├── 筛选表单 (12个筛选字段)                                │
│    │   ├── 数据表格 (Ant Design Table)                           │
│    │   └── 操作按钮 (查询、重置、导出、同步)                      │
│    │                                                              │
│  State Management: useState Hooks                                │
│  HTTP Client: Axios                                              │
│  UI Library: Ant Design 5.x                                      │
└────────────────────┬─────────────────────────────────────────────┘
                     │
                     │ REST API (JSON)
                     │
┌────────────────────▼─────────────────────────────────────────────┐
│                  后端API层 (Express.js)                           │
│                   http://localhost:3001                           │
├───────────────────────────────────────────────────────────────────┤
│  Routes: (routes/conversations.js)                               │
│    ├── POST /api/crisp/sync                    (触发同步)        │
│    ├── GET  /api/conversations                 (查询工单)        │
│    ├── GET  /api/conversations/statistics      (统计数据)        │
│    ├── POST /api/conversations/export          (导出Excel)       │
│    └── GET  /api/conversations/:id/audit-logs  (审批记录)        │
│                                                                   │
│  Middleware:                                                      │
│    ├── CORS (跨域)                                                │
│    ├── Body Parser (JSON解析)                                     │
│    └── Error Handler (错误处理)                                  │
└────────────┬──────────────────────┬──────────────────────────────┘
             │                      │
             │                      │
    ┌────────▼────────┐    ┌────────▼──────────────────────┐
    │  Services层      │    │   数据库层 (PostgreSQL)        │
    │                 │    │                               │
    │ crispService.js │◄───┤  Tables:                      │
    │  - API封装      │    │    ├── crisp_conversations    │
    │  - 数据整合     │    │    ├── audit_logs             │
    │  - 并发控制     │    │    └── sync_logs              │
    └────────┬────────┘    │                               │
             │             │  Views:                        │
             │             │    ├── v_resolution_24h       │
             │             │    ├── v_resolution_48h       │
             │             │    └── v_statistics           │
             │             │                               │
             │             │  Indexes: 10+ 索引            │
             │             └───────────────────────────────┘
             │
             │ HTTPS/JSON
             │
┌────────────▼──────────────────────────────────────────────────────┐
│                      Crisp API (第三方)                            │
│                  https://api.crisp.chat/v1                        │
├────────────────────────────────────────────────────────────────────┤
│  Endpoints:                                                        │
│    ├── GET /website/{id}/conversations/{page}  (列出对话)         │
│    ├── GET /website/{id}/conversation/{sid}/messages (获取消息)   │
│    ├── GET /website/{id}/conversation/{sid}    (获取对话详情)     │
│    └── GET /website/{id}/conversation/{sid}/meta (获取元数据)     │
│                                                                    │
│  Authentication: Bearer Token                                     │
│  Rate Limit: 需遵守API限流规则                                     │
└────────────────────────────────────────────────────────────────────┘
```

---

## 2. 数据流向

### 2.1 数据同步流程

```
┌─────────────┐
│   用户操作   │ 点击"同步Crisp数据"按钮
└──────┬──────┘
       │
       ▼
┌────────────────────────────────────────┐
│  前端发送POST请求                       │
│  /api/crisp/sync                       │
│  body: {                                │
│    start_date: "2026-06-20",           │
│    end_date: "2026-06-27",             │
│    page_size: 50                       │
│  }                                     │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  后端路由处理 (conversations.js)        │
│  - 参数验证                             │
│  - 调用 crispService.syncConversations()│
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────────────────────┐
│  crispService.syncConversations()                      │
│                                                        │
│  步骤1: 分页获取对话列表                                │
│  ├─► List Conversations (page 1, 2, 3...)            │
│  │   返回: [{session_id, created_at, status}, ...]    │
│  │                                                     │
│  步骤2: 筛选时间范围内的对话                            │
│  ├─► 过滤 created_at 在 start_date 和 end_date 之间  │
│  │                                                     │
│  步骤3: 遍历每个 session_id，并行调用3个API            │
│  ├─► 并发调用 Promise.all([                           │
│  │      getMessages(session_id),                      │
│  │      getConversation(session_id),                  │
│  │      getConversationMetas(session_id)              │
│  │   ])                                               │
│  │                                                     │
│  步骤4: 数据整合                                        │
│  ├─► 提取关键字段:                                     │
│  │      - wechat (from metas)                         │
│  │      - student_uid (from metas)                    │
│  │      - student_name (from metas)                   │
│  │      - creator_name (from conversation.assigned)   │
│  │      - message_count (统计 messages 数组长度)       │
│  │      - first_response_time (计算时间差)             │
│  │                                                     │
│  步骤5: 保存到数据库                                    │
│  └─► INSERT INTO crisp_conversations                  │
│       ON CONFLICT (session_id) DO UPDATE              │
└──────┬──────────────────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  PostgreSQL 数据库                     │
│  crisp_conversations 表新增/更新记录    │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  返回同步结果                           │
│  {                                     │
│    total_synced: 150,                  │
│    success_count: 148,                 │
│    failed_count: 2,                    │
│    failed_sessions: ["session_xxx"]    │
│  }                                     │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  前端展示同步结果                       │
│  message.success("同步成功")            │
└────────────────────────────────────────┘
```

### 2.2 查询流程

```
┌─────────────┐
│   用户操作   │ 设置筛选条件 + 点击"查询"
└──────┬──────┘
       │
       ▼
┌────────────────────────────────────────┐
│  前端发送GET请求                        │
│  /api/conversations?                   │
│    student_uid=8397627&                │
│    result_status=resolved&             │
│    page=1&page_size=20                 │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  后端路由处理                           │
│  - 构建WHERE查询条件                    │
│  - 执行数据库查询                       │
│    SELECT * FROM crisp_conversations   │
│    WHERE student_uid = '8397627'       │
│      AND result_status = '已结单'      │
│    ORDER BY created_at DESC            │
│    LIMIT 20 OFFSET 0                   │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  返回分页数据                           │
│  {                                     │
│    total: 353,                         │
│    list: [{...}, {...}],               │
│    page: 1,                            │
│    page_size: 20                       │
│  }                                     │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  前端渲染表格                           │
│  - 更新dataSource                      │
│  - 更新pagination                      │
│  - Table组件自动渲染                   │
└────────────────────────────────────────┘
```

### 2.3 统计数据流程

```
┌─────────────┐
│  页面加载    │ useEffect(() => { fetchStatistics() })
└──────┬──────┘
       │
       ▼
┌────────────────────────────────────────┐
│  GET /api/conversations/statistics     │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  数据库查询统计视图                     │
│  SELECT * FROM v_conversation_statistics│
│  SELECT * FROM v_resolution_24h        │
│  SELECT * FROM v_resolution_48h        │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  返回统计数据                           │
│  {                                     │
│    total_count: 353,                   │
│    resolved_count: 314,                │
│    resolution_rate_24h: "40.79%",      │
│    resolution_rate_48h: "60.34%",      │
│    response_rate: "45.89%"             │
│  }                                     │
└──────┬─────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────┐
│  前端渲染统计卡片                       │
│  - 24h结单率卡片                        │
│  - 48h结单率卡片                        │
│  - 回访率卡片                           │
└────────────────────────────────────────┘
```

---

## 3. 数据库ER图

```
┌──────────────────────────────────────┐
│   crisp_conversations (主表)         │
├──────────────────────────────────────┤
│  PK  id                  BIGSERIAL   │
│  UQ  session_id          VARCHAR(100)│
│      website_id          VARCHAR(100)│
│      work_order_number   VARCHAR(50) │
│                                      │
│      wechat_nickname     VARCHAR(100)│
│      student_uid         VARCHAR(50) │◄───┐
│      student_name        VARCHAR(100)│    │ 索引
│                                      │    │
│      platform            VARCHAR(50) │    │
│      platform_order_id   VARCHAR(100)│◄───┘
│                                      │
│      creator_name        VARCHAR(100)│
│      person_in_charge    VARCHAR(100)│
│      responsible_person  VARCHAR(100)│
│                                      │
│      created_at          TIMESTAMP   │◄───┐ 索引
│      updated_at          TIMESTAMP   │    │
│      last_message_at     TIMESTAMP   │    │
│                                      │    │
│      result_status       VARCHAR(20) │◄───┘
│      response_status     VARCHAR(20) │
│                                      │
│      message_count       INTEGER     │
│      first_response_time INTEGER     │
│                                      │
│      raw_metadata        JSONB       │
└──────────────┬───────────────────────┘
               │
               │ 1:N
               │
┌──────────────▼───────────────────────┐
│  conversation_audit_logs (审批记录)   │
├──────────────────────────────────────┤
│  PK  id                  BIGSERIAL   │
│  FK  conversation_id     BIGINT      │
│      operator            VARCHAR(100)│
│      action              VARCHAR(50) │
│      details             TEXT        │
│      timestamp           TIMESTAMP   │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│  sync_logs (同步日志)                 │
├──────────────────────────────────────┤
│  PK  id                  BIGSERIAL   │
│      sync_type           VARCHAR(50) │
│      start_date          DATE        │
│      end_date            DATE        │
│      total_synced        INTEGER     │
│      success_count       INTEGER     │
│      failed_count        INTEGER     │
│      failed_sessions     JSONB       │
│      started_at          TIMESTAMP   │
│      completed_at        TIMESTAMP   │
│      status              VARCHAR(20) │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│  VIEW: v_resolution_24h              │
├──────────────────────────────────────┤
│  - resolved_24h         INTEGER      │
│  - total_24h            INTEGER      │
│  - resolution_rate_24h  NUMERIC      │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│  VIEW: v_resolution_48h              │
├──────────────────────────────────────┤
│  - resolved_48h         INTEGER      │
│  - total_48h            INTEGER      │
│  - resolution_rate_48h  NUMERIC      │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│  VIEW: v_conversation_statistics     │
├──────────────────────────────────────┤
│  - total_count          INTEGER      │
│  - resolved_count       INTEGER      │
│  - unresolved_count     INTEGER      │
│  - responded_count      INTEGER      │
│  - no_response_count    INTEGER      │
│  - response_rate        NUMERIC      │
└──────────────────────────────────────┘
```

---

## 4. 技术栈详解

### 4.1 前端技术栈

| 技术 | 版本 | 用途 |
|------|------|------|
| React | 18.2.0 | UI框架 |
| Ant Design | 5.12.0 | UI组件库 |
| Vite | 5.0.0 | 构建工具 |
| Axios | 1.6.0 | HTTP客户端 |
| Day.js | 1.11.10 | 日期处理 |

### 4.2 后端技术栈

| 技术 | 版本 | 用途 |
|------|------|------|
| Node.js | >= 16.x | 运行时 |
| Express | 4.18.2 | Web框架 |
| Axios | 1.6.0 | HTTP客户端 |
| pg | 8.11.3 | PostgreSQL驱动 |
| XLSX | 0.18.5 | Excel生成 |
| node-cron | 3.0.3 | 定时任务 |

### 4.3 数据库

| 技术 | 版本 | 用途 |
|------|------|------|
| PostgreSQL | >= 13.x | 关系型数据库 |

---

## 5. 部署架构

### 5.1 开发环境

```
┌─────────────────────────────────────┐
│      开发机器 (localhost)            │
├─────────────────────────────────────┤
│                                     │
│  前端 (Vite Dev Server)             │
│  http://localhost:5173              │
│                                     │
│  后端 (nodemon)                     │
│  http://localhost:3001              │
│                                     │
│  数据库 (PostgreSQL)                │
│  localhost:5432                     │
│                                     │
└─────────────────────────────────────┘
```

### 5.2 生产环境

```
┌────────────────────────────────────────────┐
│             云服务器 / VPS                  │
├────────────────────────────────────────────┤
│                                            │
│  ┌──────────────────────────────────┐    │
│  │  Nginx (80/443)                  │    │
│  │  - 反向代理                       │    │
│  │  - 静态资源托管                   │    │
│  │  - SSL/TLS                        │    │
│  └─────┬──────────────┬─────────────┘    │
│        │              │                   │
│        │              │                   │
│  ┌─────▼────┐   ┌─────▼─────────────┐   │
│  │ 前端静态  │   │  后端服务 (PM2)    │   │
│  │ /var/www │   │  Node.js + Express │   │
│  └──────────┘   │  - 进程管理        │   │
│                 │  - 自动重启        │   │
│                 │  - 日志管理        │   │
│                 └────────┬───────────┘   │
│                          │               │
│                 ┌────────▼───────────┐   │
│                 │  PostgreSQL        │   │
│                 │  - 主从复制        │   │
│                 │  - 定期备份        │   │
│                 └────────────────────┘   │
│                                          │
└──────────────────────────────────────────┘
         │
         │ HTTPS
         │
┌────────▼──────────┐
│   Crisp API       │
│   (第三方服务)     │
└───────────────────┘
```

---

## 6. 安全架构

### 6.1 认证与授权（待实现）

```
┌─────────────┐
│   用户登录   │
└──────┬──────┘
       │
       ▼
┌────────────────────────────────┐
│  JWT Token 生成                │
│  - 用户信息 + 权限              │
│  - 过期时间: 7天                │
└──────┬─────────────────────────┘
       │
       ▼
┌────────────────────────────────┐
│  前端存储 Token                 │
│  localStorage.setItem("token")  │
└──────┬─────────────────────────┘
       │
       ▼
┌────────────────────────────────┐
│  每次API请求携带Token           │
│  Authorization: Bearer <token>  │
└──────┬─────────────────────────┘
       │
       ▼
┌────────────────────────────────┐
│  后端验证Token                  │
│  - 解密JWT                      │
│  - 检查过期时间                 │
│  - 验证权限                     │
└────────────────────────────────┘
```

### 6.2 数据保护

- **API Token**: 存储在环境变量，不提交到Git
- **数据库密码**: 使用强密码，限制访问IP
- **SQL注入**: 使用参数化查询
- **XSS防护**: React自动转义输出
- **CORS**: 限制允许的源

---

## 7. 性能优化策略

### 7.1 前端优化
- **代码分割**: 路由懒加载
- **缓存**: Service Worker + HTTP缓存
- **CDN**: 静态资源CDN加速
- **压缩**: Gzip/Brotli压缩

### 7.2 后端优化
- **数据库连接池**: 复用连接
- **索引优化**: 常用查询字段建索引
- **缓存**: Redis缓存统计数据（TTL 5分钟）
- **限流**: 防止API滥用

### 7.3 数据库优化
- **索引**: 10+ 索引覆盖常用查询
- **视图**: 预计算统计数据
- **分区表**: 按时间分区（数据量大时）
- **读写分离**: 主从复制

---

## 8. 监控与日志

### 8.1 日志系统

```
┌─────────────────────────────────┐
│  应用层日志                      │
│  - console.log()                │
│  - Winston/Bunyan (可选)        │
└──────┬──────────────────────────┘
       │
       ▼
┌─────────────────────────────────┐
│  PM2日志                         │
│  - logs/backend.log             │
│  - logs/error.log               │
└──────┬──────────────────────────┘
       │
       ▼
┌─────────────────────────────────┐
│  数据库日志                      │
│  - sync_logs 表                 │
│  - PostgreSQL慢查询日志         │
└─────────────────────────────────┘
```

### 8.2 监控指标

- **系统指标**: CPU、内存、磁盘
- **应用指标**: 请求数、响应时间、错误率
- **业务指标**: 同步成功率、数据量、用户活跃度

---

## 9. 扩展性设计

### 9.1 水平扩展

```
┌──────────────────┐
│  Load Balancer   │ (Nginx/HAProxy)
└────────┬─────────┘
         │
    ┌────┴────┐
    │         │
┌───▼──┐  ┌──▼───┐
│ Node │  │ Node │ (多个后端实例)
│  1   │  │  2   │
└───┬──┘  └──┬───┘
    │         │
    └────┬────┘
         │
    ┌────▼─────┐
    │PostgreSQL│ (主从复制)
    └──────────┘
```

### 9.2 功能扩展

- **插件系统**: 支持自定义数据源
- **多租户**: 支持多个Crisp账号
- **国际化**: i18n支持多语言
- **主题**: 支持自定义主题

---

**文档版本**: v1.0  
**最后更新**: 2026-06-27  
**维护者**: 技术团队
