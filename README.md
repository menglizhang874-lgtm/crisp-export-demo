# Crisp会话管理系统

> 一个整合Crisp API的客服会话数据管理系统，解决Crisp缺乏原生批量导出功能的问题

## 📺 在线Demo

**🚀 [点击查看在线Demo](https://yourusername.github.io/crisp-export-demo/)**

- [Crisp会话管理Demo](https://yourusername.github.io/crisp-export-demo/crisp-session-demo.html) - 完整的会话管理界面
- [工单管理Demo](https://yourusername.github.io/crisp-export-demo/demo.html) - 工单管理参考界面

## ✨ 核心功能

### 🔗 数据整合
系统整合Crisp的**4个API端点**，将分散的数据统一到一行显示：

1. **List Conversations** - 获取对话列表（会话ID、创建时间、状态）
2. **Get Messages** - 获取消息内容（消息数、首次响应时间）
3. **Get Conversation** - 获取会话详情（用户信息、受理人）
4. **Get Metas** - 获取元数据（标签、自定义字段）

### 📊 功能特性

- ✅ **智能筛选**: 按会话ID、用户ID、昵称、邮箱、时间范围、状态筛选
- ✅ **日历选择**: 使用日历控件选择日期范围，支持中文界面
- ✅ **周期导出**: 按指定时间周期批量导出会话数据
- ✅ **批量操作**: 支持勾选多个会话批量导出
- ✅ **数据同步**: 一键从Crisp同步最新数据
- ✅ **消息查看**: 查看完整的对话消息记录
- ✅ **元数据查看**: 查看会话的自定义字段和标签
- ✅ **定时同步**: 支持配置定时任务自动同步数据  

---

## 🎯 功能特性

### 1️⃣ 数据同步
- **自动同步**: 定时任务每30分钟增量同步
- **手动同步**: 支持指定时间范围批量拉取
- **断点续传**: 失败记录可重新同步

### 2️⃣ 工单池管理
- **多维筛选**: 学员UID、微信昵称、工单编号、时间范围等
- **状态管理**: 结单状态、回访状态实时更新
- **分页浏览**: 支持大数据量快速加载

### 3️⃣ 统计看板
- **24小时结单率**: 快速响应效率指标
- **48小时结单率**: 问题解决效率指标
- **回访率**: 客户满意度跟进指标
- **实时数据**: 工单数量、未回访数量等

### 4️⃣ 数据导出
- **Excel导出**: 筛选结果一键导出
- **自定义字段**: 可配置导出列
- **批量操作**: 支持批量更新状态

### 5️⃣ 审批记录
- **操作追踪**: 完整记录每次编辑历史
- **责任明确**: 操作人、时间、详情清晰可查

---

## 🛠 技术栈

### 前端
- **框架**: React 18
- **UI库**: Ant Design 5.x
- **构建工具**: Vite
- **HTTP客户端**: Axios
- **日期处理**: Day.js

### 后端
- **运行时**: Node.js 16+
- **框架**: Express
- **HTTP客户端**: Axios
- **定时任务**: Node-cron
- **Excel生成**: XLSX

### 数据库
- **主库**: PostgreSQL 13+
- **备选**: MongoDB 5+

### 第三方API
- **Crisp API**: v1
- **鉴权方式**: Bearer Token

---

## 📁 目录结构

```
crisp-export-demo/
├── README.md                    # 项目说明（本文件）
├── DEPLOYMENT.md                # 部署指南
├── USAGE.md                     # 使用手册
├── quick-start.sh               # 快速启动脚本
├── stop.sh                      # 停止服务脚本
│
├── api-design/                  # 📝 API设计文档
│   └── data-structure.md        # 数据结构与接口设计
│
├── backend/                     # 🔧 后端服务
│   ├── package.json
│   ├── server.js                # 主服务入口
│   ├── .env.example             # 环境变量模板
│   ├── routes/
│   │   └── conversations.js     # 工单API路由
│   ├── services/
│   │   └── crispService.js      # Crisp API封装
│   └── database/
│       └── schema.sql            # 数据库表结构
│
├── frontend/                    # 🎨 前端界面
│   ├── package.json
│   ├── src/
│   │   ├── pages/
│   │   │   ├── ConversationPool.jsx    # 工单池主页面
│   │   │   └── ConversationPool.css
│   │   └── ...
│   └── ...
│
└── logs/                        # 📊 运行日志（自动生成）
    ├── backend.log
    ├── frontend.log
    ├── backend.pid
    └── frontend.pid
```

---

## 🚀 快速开始

### 前置要求
- Node.js >= 16.x
- PostgreSQL >= 13.x
- Crisp API Token ([获取方法](https://docs.crisp.chat/references/rest-api/v1/#authentication))

### 一键启动（推荐）

```bash
# 1. 克隆项目
git clone <repository-url>
cd crisp-export-demo

# 2. 配置环境变量
cp backend/.env.example backend/.env
# 编辑 backend/.env，填入 CRISP_WEBSITE_ID 和 CRISP_API_TOKEN

# 3. 创建数据库
psql -U postgres
CREATE DATABASE crisp_export;
\q

psql -U postgres -d crisp_export -f backend/database/schema.sql

# 4. 一键启动
./quick-start.sh
```

脚本会自动：
- 安装前后端依赖
- 启动后端服务（端口 3001）
- 启动前端服务（端口 5173）
- 打开浏览器

### 手动启动

**后端**:
```bash
cd backend
npm install
npm run dev  # 开发模式
# npm start  # 生产模式
```

**前端**:
```bash
cd frontend
npm install
npm run dev
```

### 停止服务

```bash
./stop.sh
# 或手动: kill <PID>
```

---

## 📖 核心文档

| 文档 | 说明 |
|------|------|
| [DEPLOYMENT.md](DEPLOYMENT.md) | 生产环境部署指南（Nginx、PM2、SSL配置） |
| [USAGE.md](USAGE.md) | 功能使用手册、API接口文档 |
| [api-design/data-structure.md](api-design/data-structure.md) | 数据模型、字段映射、接口设计 |

---

## 🔗 API端点

### 后端接口
- **健康检查**: `GET /health`
- **同步数据**: `POST /api/crisp/sync`
- **查询工单**: `GET /api/conversations`
- **统计数据**: `GET /api/conversations/statistics`
- **导出Excel**: `POST /api/conversations/export`
- **审批记录**: `GET /api/conversations/:id/audit-logs`

### Crisp API（需要封装）
- **列出对话**: `GET /v1/website/{website_id}/conversations/{page}`
- **获取消息**: `GET /v1/website/{website_id}/conversation/{session_id}/messages`
- **获取详情**: `GET /v1/website/{website_id}/conversation/{session_id}`
- **获取元数据**: `GET /v1/website/{website_id}/conversation/{session_id}/meta`

详细接口文档见 [USAGE.md](USAGE.md)

---

## 📊 数据库设计

### 主表: `crisp_conversations`
存储整合后的对话数据，包含：
- 基本信息：工单编号、session_id
- 用户信息：微信昵称、学员UID、学员姓名
- 平台信息：创建平台、平台工单编号
- 负责人信息：创建人、当前负责人、责任人
- 状态信息：结单状态、回访状态
- 统计信息：消息数量、首次响应时间

### 辅助表
- `conversation_audit_logs`: 操作审批记录
- `sync_logs`: 数据同步日志

详细表结构见 [backend/database/schema.sql](backend/database/schema.sql)

---

## 🎯 界面预览

### 工单池主界面
参考提供的截图：
- **顶部**: 24h/48h结单率、回访率统计卡片
- **筛选区**: 学员UID、微信昵称、时间范围等筛选条件
- **数据表格**: 工单列表，支持分页、排序
- **操作栏**: 查询、重置、导出、同步按钮

（实际界面参考 `frontend/src/pages/ConversationPool.jsx`）

---

## 🔄 数据流程

```
┌─────────────┐
│  Crisp API  │ (对话数据源)
└──────┬──────┘
       │ API调用
       ▼
┌──────────────────────────────────┐
│  后端服务 (crispService.js)      │
│  - 调用4个API端点                │
│  - 数据整合与映射                │
│  - 计算统计指标                  │
└──────┬───────────────────────────┘
       │ 存储
       ▼
┌──────────────────────────────────┐
│  PostgreSQL 数据库                │
│  - crisp_conversations (主表)    │
│  - conversation_audit_logs       │
└──────┬───────────────────────────┘
       │ 查询
       ▼
┌──────────────────────────────────┐
│  后端API (Express路由)            │
│  - /api/conversations            │
│  - /api/conversations/statistics │
└──────┬───────────────────────────┘
       │ HTTP
       ▼
┌──────────────────────────────────┐
│  前端界面 (React + Ant Design)    │
│  - 筛选表单                       │
│  - 数据表格                       │
│  - 统计看板                       │
└──────────────────────────────────┘
```

---

## 🛡 数据字段映射

| 客服工作台字段 | Crisp API来源 | 映射逻辑 |
|----------------|---------------|----------|
| 工单编号 | `session_id` | 取后3位或自增 |
| 微信昵称 | `Get Metas → wechat` | 直接映射 |
| 学员UID | `Get Metas → student_uid` | 直接映射 |
| 学员姓名 | `Get Metas → student_name` | 直接映射 |
| 工单创建平台 | `Get Metas → platform` | 直接映射 |
| 工单创建人 | `Get Conversation → assigned.nickname` | 直接映射 |
| 结单状态 | `Get Conversation → status` | `resolved` → 已结单<br>`unresolved` → 未结单 |
| 消息数量 | `Get Messages` | 统计消息数组长度 |
| 首次响应时间 | `Get Messages` | 计算用户首条与客服首条消息时间差 |

完整映射规则见 [api-design/data-structure.md](api-design/data-structure.md)

---

## 🧪 测试

### 健康检查
```bash
curl http://localhost:3001/health
```

### 测试同步接口
```bash
curl -X POST http://localhost:3001/api/crisp/sync \
  -H "Content-Type: application/json" \
  -d '{
    "website_id": "YOUR_WEBSITE_ID",
    "start_date": "2026-06-20",
    "end_date": "2026-06-27",
    "page_size": 50
  }'
```

### 测试查询接口
```bash
curl "http://localhost:3001/api/conversations?page=1&page_size=20"
```

---

## ⚙️ 配置说明

### 环境变量 (backend/.env)

```env
# 服务器配置
PORT=3001
NODE_ENV=production

# Crisp API配置（必填）
CRISP_WEBSITE_ID=your_website_id
CRISP_API_TOKEN=your_api_token

# 数据库配置
DATABASE_URL=postgresql://user:password@localhost:5432/crisp_export

# 定时任务
SYNC_CRON_SCHEDULE=0 */30 * * * *  # 每30分钟
```

### 定时同步配置

修改 `backend/server.js`:
```javascript
cron.schedule('*/30 * * * *', async () => {
  // 每30分钟同步最近24小时数据
});
```

---

## 🐛 故障排查

### 问题1: 后端启动失败
```bash
# 检查端口占用
lsof -i :3001

# 查看日志
cat logs/backend.log
```

### 问题2: Crisp API调用失败
- 检查 `.env` 中的 `CRISP_API_TOKEN`
- 验证 `CRISP_WEBSITE_ID`
- 测试API连通性:
  ```bash
  curl -H "Authorization: Bearer YOUR_TOKEN" \
    https://api.crisp.chat/v1/website/YOUR_WEBSITE_ID/conversations/1
  ```

### 问题3: 数据库连接错误
```bash
# 检查PostgreSQL状态
pg_isready

# 测试连接
psql $DATABASE_URL
```

更多问题见 [USAGE.md - 常见问题](USAGE.md#常见问题)

---

## 📈 性能优化建议

1. **数据库索引**: 已在 `schema.sql` 中配置常用查询字段索引
2. **分页加载**: 前端默认每页20条，可调整
3. **API限流**: Crisp API每次请求间隔1秒，避免触发限流
4. **缓存策略**: 统计数据可缓存5分钟
5. **批量同步**: 首次同步建议按周分批，避免超时

---

## 🚧 扩展开发建议

### 待实现功能
- [ ] 工单分类自动标记（基于关键词/AI）
- [ ] 自动回访提醒（钉钉/企业微信推送）
- [ ] 客服绩效统计（处理速度、满意度）
- [ ] 实时数据看板（WebSocket推送）
- [ ] 批量操作（批量分配、批量结单）
- [ ] 高级报表（按天/周/月聚合分析）

### 集成建议
- **企业微信**: 工单创建/更新通知
- **钉钉**: 回访提醒
- **Jira**: 工单流转同步
- **Grafana**: 实时监控面板

---

## 📄 许可证

本项目为内部Demo，版权归属[公司名称]所有。

---

## 🤝 贡献指南

1. Fork本仓库
2. 创建特性分支: `git checkout -b feature/new-feature`
3. 提交代码: `git commit -m 'Add new feature'`
4. 推送分支: `git push origin feature/new-feature`
5. 提交Pull Request

---

## 📞 技术支持

- **文档中心**: 查看 `DEPLOYMENT.md` 和 `USAGE.md`
- **API文档**: [Crisp API官方文档](https://docs.crisp.chat/references/rest-api/v1/)
- **问题反馈**: [GitHub Issues]或联系技术负责人

---

## 🎉 致谢

- **Crisp**: 提供强大的客服API
- **Ant Design**: 优秀的React UI框架
- **社区贡献者**: 感谢所有参与测试和反馈的同事

---

**最后更新**: 2026-06-27  
**项目状态**: ✅ Demo可运行，生产部署需补充鉴权和监控模块
