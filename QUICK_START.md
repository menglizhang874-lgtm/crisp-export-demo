# Crisp会话管理系统 - 快速启动指南

## 🚀 一键部署（推荐）

```bash
# 1. 进入项目目录
cd /Users/tal/crisp-export-demo

# 2. 运行部署脚本
./setup-crisp.sh
```

脚本会自动完成：
- ✅ 环境检查
- ✅ 配置Crisp API
- ✅ 创建数据库
- ✅ 安装依赖
- ✅ 启动服务

**所需信息**：
- Crisp Website ID
- Crisp API Token  
- 数据库密码

---

## 📋 手动部署步骤

### 1️⃣ 获取Crisp凭证

访问：https://app.crisp.chat/

**Website ID**:
```
从URL获取：https://app.crisp.chat/website/{website_id}/...
```

**API Token**:
```
Settings → API → Generate new token
权限：website:conversation:* (全部会话相关权限)
```

### 2️⃣ 测试API连接

```bash
curl -X GET "https://api.crisp.chat/v1/website/{WEBSITE_ID}/conversations/1" \
  -H "Authorization: Bearer {TOKEN}" \
  -H "X-Crisp-Tier: plugin"
```

### 3️⃣ 创建数据库

```bash
psql -U postgres

CREATE DATABASE crisp_sessions;
CREATE USER crisp_user WITH PASSWORD 'your_password';
GRANT ALL PRIVILEGES ON DATABASE crisp_sessions TO crisp_user;
\q

psql -U postgres -d crisp_sessions -f backend/database/schema.sql
```

### 4️⃣ 配置后端

```bash
cd backend

# 安装依赖
npm install

# 配置环境变量
cp .env.example .env
nano .env  # 填入Crisp凭证和数据库信息

# 启动服务
npm start
```

### 5️⃣ 配置前端

```bash
cd frontend

# 安装依赖
npm install

# 启动服务
npm run dev
```

### 6️⃣ 访问系统

打开浏览器：http://localhost:5173

---

## 🔄 首次同步数据

### 方法1: 通过界面

1. 打开 http://localhost:5173
2. 点击 **"同步Crisp数据"** 按钮
3. 等待同步完成

### 方法2: 通过API

```bash
curl -X POST "http://localhost:3001/api/crisp/sync" \
  -H "Content-Type: application/json" \
  -d '{
    "start_date": "2026-06-20",
    "end_date": "2026-06-27",
    "page_size": 50
  }'
```

### 方法3: 通过脚本

```bash
cd backend
node scripts/manual-sync.js 2026-06-20 2026-06-27
```

---

## 📊 数据整合说明

系统会自动调用4个Crisp API并整合数据：

```
1. List Conversations
   ↓ 获取会话列表和session_id
   
2. 对每个session_id并行调用:
   ├─→ Get Messages (消息内容)
   ├─→ Get Conversation (会话详情)
   └─→ Get Metas (元数据)
   
3. 整合数据到一行：
   session_id | user_id | messages | status | tags | ...
```

**整合字段映射**:

| 界面字段 | Crisp API来源 |
|---------|---------------|
| 会话ID | List Conversations → session_id |
| 用户ID | Get Conversation → people.user.user_id |
| 用户昵称 | Get Conversation → people.user.nickname |
| 用户邮箱 | Get Conversation → people.user.email |
| 当前受理人 | Get Conversation → assigned.nickname |
| 会话创建时间 | List Conversations → created_at |
| 最后更新时间 | Get Messages → 最后一条消息时间 |
| 消息数 | Get Messages → messages.length |
| 会话状态 | Get Conversation → status |
| 标签 | Get Metas → tags |

---

## 🛠 常用命令

### 服务管理

```bash
# 启动所有服务
./quick-start.sh

# 停止所有服务
./stop.sh

# 重启服务
./stop.sh && ./quick-start.sh

# 查看后端日志
tail -f logs/backend.log

# 查看前端日志
tail -f logs/frontend.log
```

### 数据库操作

```bash
# 连接数据库
psql -U crisp_user -d crisp_sessions

# 查看会话数量
SELECT COUNT(*) FROM crisp_conversations;

# 查看最近的会话
SELECT session_id, user_nickname, created_at, status 
FROM crisp_conversations 
ORDER BY created_at DESC 
LIMIT 10;

# 查看同步日志
SELECT * FROM sync_logs ORDER BY started_at DESC LIMIT 5;

# 清空数据（谨慎！）
TRUNCATE TABLE crisp_conversations CASCADE;
```

### 数据同步

```bash
# 手动同步最近7天
cd backend
node scripts/manual-sync.js

# 同步指定日期
node scripts/manual-sync.js 2026-06-20 2026-06-27

# 通过API同步
curl -X POST http://localhost:3001/api/crisp/sync \
  -H "Content-Type: application/json" \
  -d '{"start_date":"2026-06-20","end_date":"2026-06-27","page_size":50}'
```

---

## 🔍 检查部署状态

```bash
# 1. 检查后端服务
curl http://localhost:3001/health

# 2. 检查前端服务
curl http://localhost:5173

# 3. 检查数据库连接
psql -U crisp_user -d crisp_sessions -c "SELECT NOW();"

# 4. 检查Crisp API
curl -H "Authorization: Bearer YOUR_TOKEN" \
  https://api.crisp.chat/v1/website/YOUR_WEBSITE_ID/conversations/1

# 5. 查看数据量
psql -U crisp_user -d crisp_sessions -c \
  "SELECT COUNT(*) as total FROM crisp_conversations;"
```

---

## ⚠️ 常见问题

### Q1: 端口被占用

```bash
# 查看占用3001端口的进程
lsof -i :3001

# 杀死进程
kill -9 <PID>

# 或修改端口
# 编辑 backend/.env
PORT=3002
```

### Q2: Crisp API 401错误

**原因**: Token无效或已过期

**解决**:
1. 重新生成Token
2. 更新 `backend/.env` 中的 `CRISP_API_TOKEN`
3. 重启后端服务

### Q3: 数据库连接失败

```bash
# 检查PostgreSQL是否运行
pg_isready

# 启动PostgreSQL
brew services start postgresql  # macOS
sudo systemctl start postgresql # Linux

# 测试连接
psql -U crisp_user -d crisp_sessions
```

### Q4: 同步数据为空

**检查步骤**:
1. 确认时间范围有数据：登录Crisp控制台查看
2. 查看同步日志：`SELECT * FROM sync_logs;`
3. 查看失败原因：检查 `logs/backend.log`
4. 重新手动同步：`node scripts/manual-sync.js`

### Q5: 前端无法连接后端

**检查**:
1. 后端是否运行：`curl http://localhost:3001/health`
2. 前端配置是否正确：查看 `frontend/.env`
3. 浏览器控制台是否有CORS错误

---

## 🎯 验证部署成功

部署成功的标志：

✅ **后端**:
```bash
curl http://localhost:3001/health
# 返回: {"status":"ok","timestamp":"..."}
```

✅ **前端**:
- 访问 http://localhost:5173 可以看到界面
- 筛选表单可以正常使用

✅ **数据库**:
```bash
psql -U crisp_user -d crisp_sessions -c "\dt"
# 显示: crisp_conversations, audit_logs, sync_logs
```

✅ **数据同步**:
- 点击"同步Crisp数据"按钮成功
- 表格中可以看到数据
- 可以按会话ID搜索

---

## 📚 相关文档

- **完整部署指南**: [CRISP_DEPLOYMENT_GUIDE.md](CRISP_DEPLOYMENT_GUIDE.md)
- **使用手册**: [USAGE.md](USAGE.md)
- **技术架构**: [ARCHITECTURE.md](ARCHITECTURE.md)
- **Crisp API文档**: https://docs.crisp.chat/references/rest-api/v1/

---

## 💡 小贴士

1. **定时同步**: 修改 `backend/.env` 中的 `SYNC_CRON_SCHEDULE`
2. **数据导出**: 使用"按周期导出"功能可以导出指定时间范围的会话
3. **批量操作**: 勾选多个会话可以批量导出
4. **查看消息**: 点击"查看消息"可以看到完整对话记录
5. **性能优化**: 首次同步建议按周分批，避免数据量过大

---

**最后更新**: 2026-06-27  
**需要帮助？** 查看 [CRISP_DEPLOYMENT_GUIDE.md](CRISP_DEPLOYMENT_GUIDE.md) 的常见问题章节
