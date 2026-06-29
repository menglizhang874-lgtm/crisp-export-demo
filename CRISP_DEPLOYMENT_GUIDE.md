# Crisp会话管理系统 - 完整部署指南

## 📋 目录
1. [获取Crisp API凭证](#1-获取crisp-api凭证)
2. [系统环境准备](#2-系统环境准备)
3. [数据库配置](#3-数据库配置)
4. [后端服务部署](#4-后端服务部署)
5. [Crisp API集成测试](#5-crisp-api集成测试)
6. [前端部署](#6-前端部署)
7. [数据同步配置](#7-数据同步配置)
8. [常见问题排查](#8-常见问题排查)

---

## 1. 获取Crisp API凭证

### 1.1 登录Crisp控制台

访问：https://app.crisp.chat/

### 1.2 获取Website ID

1. 登录后，在左侧导航栏选择你的网站
2. 进入 **Settings → Website Settings**
3. 在URL中可以看到Website ID，格式如：`https://app.crisp.chat/website/{website_id}/...`
4. 复制这个 `website_id`（通常是UUID格式）

**示例**：
```
https://app.crisp.chat/website/8c4e3f2a-1b9d-4e7c-a5f3-9d8e2c1b7a6f/inbox/
                                ↑________________________________↑
                                      这就是 Website ID
```

### 1.3 生成API Token

1. 进入 **Settings → API**
2. 在 **REST API** 部分，点击 **Generate new token**
3. 输入Token名称（如：`crisp-session-export`）
4. 选择权限：
   - ✅ `website:conversation:sessions` (必须)
   - ✅ `website:conversation:messages` (必须)
   - ✅ `website:conversation:meta` (必须)
5. 点击 **Create** 生成Token
6. **重要**：立即复制并保存Token，离开页面后无法再次查看！

**Token格式示例**：
```
c7e9f8d2-4a6b-3e1c-9d5f-8a7b6c4d3e2f
```

### 1.4 测试API连接

使用curl测试凭证是否有效：

```bash
# 替换 {YOUR_TOKEN} 和 {YOUR_WEBSITE_ID}
curl -X GET "https://api.crisp.chat/v1/website/{YOUR_WEBSITE_ID}/conversations/1" \
  -H "Authorization: Bearer {YOUR_TOKEN}" \
  -H "X-Crisp-Tier: plugin"
```

**成功响应示例**：
```json
{
  "data": [
    {
      "session_id": "session_xxx",
      "website_id": "xxx",
      "created_at": 1719475572000
    }
  ]
}
```

---

## 2. 系统环境准备

### 2.1 安装Node.js

**macOS**:
```bash
brew install node@18
```

**Ubuntu/Debian**:
```bash
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs
```

**验证安装**:
```bash
node -v  # 应显示 v18.x.x 或更高版本
npm -v   # 应显示 9.x.x 或更高版本
```

### 2.2 安装PostgreSQL

**macOS**:
```bash
brew install postgresql@15
brew services start postgresql@15
```

**Ubuntu/Debian**:
```bash
sudo apt update
sudo apt install postgresql postgresql-contrib
sudo systemctl start postgresql
sudo systemctl enable postgresql
```

**验证安装**:
```bash
psql --version  # 应显示 PostgreSQL 15.x
```

### 2.3 安装Git（可选）

```bash
# macOS
brew install git

# Ubuntu/Debian
sudo apt install git
```

---

## 3. 数据库配置

### 3.1 创建数据库

```bash
# 连接到PostgreSQL
sudo -u postgres psql

# 或者（如果没有设置密码）
psql -U postgres
```

在PostgreSQL命令行中执行：

```sql
-- 创建数据库
CREATE DATABASE crisp_sessions;

-- 创建用户（可选，提高安全性）
CREATE USER crisp_user WITH PASSWORD 'your_secure_password_here';

-- 授予权限
GRANT ALL PRIVILEGES ON DATABASE crisp_sessions TO crisp_user;

-- 退出
\q
```

### 3.2 执行数据库表结构

进入项目目录：

```bash
cd /Users/tal/crisp-export-demo
```

执行SQL脚本：

```bash
psql -U postgres -d crisp_sessions -f backend/database/schema.sql
```

### 3.3 验证表创建

```bash
psql -U postgres -d crisp_sessions
```

```sql
-- 列出所有表
\dt

-- 应该看到以下表：
-- crisp_conversations
-- conversation_audit_logs
-- sync_logs

-- 查看表结构
\d crisp_conversations

-- 退出
\q
```

---

## 4. 后端服务部署

### 4.1 进入后端目录

```bash
cd backend
```

### 4.2 安装依赖

```bash
npm install
```

**安装的主要包**：
- express - Web框架
- axios - HTTP客户端（调用Crisp API）
- pg - PostgreSQL驱动
- dotenv - 环境变量管理
- cors - 跨域支持
- node-cron - 定时任务
- xlsx - Excel导出

### 4.3 配置环境变量

复制环境变量模板：

```bash
cp .env.example .env
```

编辑 `.env` 文件：

```bash
nano .env
# 或使用你喜欢的编辑器：code .env / vim .env
```

填入以下配置：

```env
# 服务器配置
PORT=3001
NODE_ENV=production

# Crisp API配置（必填！）
CRISP_WEBSITE_ID=8c4e3f2a-1b9d-4e7c-a5f3-9d8e2c1b7a6f  # 替换为你的Website ID
CRISP_API_TOKEN=c7e9f8d2-4a6b-3e1c-9d5f-8a7b6c4d3e2f    # 替换为你的API Token

# 数据库配置
DATABASE_URL=postgresql://crisp_user:your_secure_password_here@localhost:5432/crisp_sessions

# 定时同步配置（可选）
SYNC_CRON_SCHEDULE=0 */30 * * * *  # 每30分钟同步一次
SYNC_ENABLED=true                   # 是否启用自动同步
```

**重要提示**：
- ⚠️ 不要将 `.env` 文件提交到Git
- ⚠️ 确保 `CRISP_WEBSITE_ID` 和 `CRISP_API_TOKEN` 正确无误

### 4.4 更新后端代码以连接数据库

编辑 `backend/database/db.js`（需要创建）：

```javascript
const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: process.env.NODE_ENV === 'production' ? { rejectUnauthorized: false } : false
});

// 测试连接
pool.query('SELECT NOW()', (err, res) => {
  if (err) {
    console.error('❌ 数据库连接失败:', err);
  } else {
    console.log('✅ 数据库连接成功:', res.rows[0].now);
  }
});

module.exports = pool;
```

### 4.5 更新路由以使用真实数据库

编辑 `backend/routes/conversations.js`，将Mock数据替换为真实查询：

```javascript
const pool = require('../database/db');

// 查询会话列表（替换原来的Mock数据）
router.get('/conversations', async (req, res) => {
  try {
    const {
      session_id,
      user_id,
      user_nickname,
      user_email,
      status,
      assigned_to,
      created_at_start,
      created_at_end,
      page = 1,
      page_size = 10
    } = req.query;

    // 构建查询条件
    let whereClause = [];
    let values = [];
    let valueIndex = 1;

    if (session_id) {
      whereClause.push(`session_id LIKE $${valueIndex}`);
      values.push(`%${session_id}%`);
      valueIndex++;
    }

    if (user_id) {
      whereClause.push(`user_id = $${valueIndex}`);
      values.push(user_id);
      valueIndex++;
    }

    if (user_nickname) {
      whereClause.push(`user_nickname LIKE $${valueIndex}`);
      values.push(`%${user_nickname}%`);
      valueIndex++;
    }

    if (status) {
      whereClause.push(`status = $${valueIndex}`);
      values.push(status);
      valueIndex++;
    }

    if (created_at_start && created_at_end) {
      whereClause.push(`created_at BETWEEN $${valueIndex} AND $${valueIndex + 1}`);
      values.push(created_at_start, created_at_end);
      valueIndex += 2;
    }

    const whereSQL = whereClause.length > 0 ? `WHERE ${whereClause.join(' AND ')}` : '';

    // 查询总数
    const countQuery = `SELECT COUNT(*) FROM crisp_conversations ${whereSQL}`;
    const countResult = await pool.query(countQuery, values);
    const total = parseInt(countResult.rows[0].count);

    // 查询数据
    const offset = (page - 1) * page_size;
    const dataQuery = `
      SELECT * FROM crisp_conversations 
      ${whereSQL} 
      ORDER BY created_at DESC 
      LIMIT $${valueIndex} OFFSET $${valueIndex + 1}
    `;
    values.push(page_size, offset);

    const dataResult = await pool.query(dataQuery, values);

    res.json({
      code: 0,
      data: {
        total,
        list: dataResult.rows,
        page: parseInt(page),
        page_size: parseInt(page_size)
      }
    });
  } catch (error) {
    console.error('Query error:', error);
    res.status(500).json({
      code: 1,
      message: '查询失败',
      error: error.message
    });
  }
});
```

### 4.6 启动后端服务

**开发模式**（带自动重启）：
```bash
npm run dev
```

**生产模式**：
```bash
npm start
```

**使用PM2管理（推荐生产环境）**：

```bash
# 全局安装PM2
npm install -g pm2

# 启动服务
pm2 start server.js --name crisp-backend

# 查看状态
pm2 status

# 查看日志
pm2 logs crisp-backend

# 开机自启
pm2 startup
pm2 save

# 停止服务
pm2 stop crisp-backend

# 重启服务
pm2 restart crisp-backend
```

### 4.7 验证后端服务

**健康检查**：
```bash
curl http://localhost:3001/health
```

**预期返回**：
```json
{
  "status": "ok",
  "timestamp": "2026-06-27T12:00:00.000Z"
}
```

---

## 5. Crisp API集成测试

### 5.1 测试列出对话

```bash
curl -X GET "http://localhost:3001/api/crisp/test-list" \
  -H "Content-Type: application/json"
```

### 5.2 手动触发同步

```bash
curl -X POST "http://localhost:3001/api/crisp/sync" \
  -H "Content-Type: application/json" \
  -d '{
    "start_date": "2026-06-20",
    "end_date": "2026-06-27",
    "page_size": 50
  }'
```

**成功响应示例**：
```json
{
  "code": 0,
  "message": "同步成功",
  "data": {
    "total_synced": 150,
    "success_count": 148,
    "failed_count": 2,
    "failed_sessions": ["session_xxx"]
  }
}
```

### 5.3 查询已同步的数据

```bash
curl -X GET "http://localhost:3001/api/conversations?page=1&page_size=10"
```

### 5.4 查看同步日志

```bash
psql -U postgres -d crisp_sessions

SELECT * FROM sync_logs ORDER BY started_at DESC LIMIT 5;
```

---

## 6. 前端部署

### 6.1 进入前端目录

```bash
cd ../frontend
```

### 6.2 安装依赖

```bash
npm install
```

### 6.3 配置API地址

创建 `.env` 文件：

```bash
# 开发环境
VITE_API_BASE_URL=http://localhost:3001

# 生产环境（部署时修改为实际域名）
# VITE_API_BASE_URL=https://your-domain.com/api
```

### 6.4 启动前端开发服务器

```bash
npm run dev
```

访问：http://localhost:5173

### 6.5 生产环境构建

```bash
npm run build
```

构建产物在 `dist/` 目录，可以部署到Nginx。

### 6.6 Nginx配置（生产环境）

创建 `/etc/nginx/sites-available/crisp-sessions`：

```nginx
server {
    listen 80;
    server_name your-domain.com;

    # 前端静态文件
    root /var/www/crisp-sessions/dist;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    # 后端API代理
    location /api {
        proxy_pass http://localhost:3001;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_cache_bypass $http_upgrade;
    }
}
```

启用配置：

```bash
sudo ln -s /etc/nginx/sites-available/crisp-sessions /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

---

## 7. 数据同步配置

### 7.1 配置定时同步

编辑 `backend/server.js`，添加定时任务：

```javascript
const cron = require('node-cron');
const CrispService = require('./services/crispService');

// 定时同步任务
if (process.env.SYNC_ENABLED === 'true') {
  const schedule = process.env.SYNC_CRON_SCHEDULE || '0 */30 * * * *';
  
  cron.schedule(schedule, async () => {
    console.log('⏰ 开始定时同步Crisp数据...');
    
    const crispService = new CrispService(
      process.env.CRISP_WEBSITE_ID,
      process.env.CRISP_API_TOKEN
    );

    try {
      // 同步最近24小时的数据
      const result = await crispService.syncConversations({
        startDate: new Date(Date.now() - 24 * 60 * 60 * 1000),
        endDate: new Date(),
        pageSize: 50
      });

      console.log('✅ 定时同步完成:', result);
    } catch (error) {
      console.error('❌ 定时同步失败:', error.message);
    }
  });

  console.log(`✅ 定时同步任务已启动: ${schedule}`);
}
```

### 7.2 Cron表达式说明

```
┌───────────── 秒 (0-59)
│ ┌─────────── 分钟 (0-59)
│ │ ┌───────── 小时 (0-23)
│ │ │ ┌─────── 日期 (1-31)
│ │ │ │ ┌───── 月份 (1-12)
│ │ │ │ │ ┌─── 星期 (0-7, 0和7都表示周日)
│ │ │ │ │ │
* * * * * *
```

**常用配置**：
```env
# 每30分钟
SYNC_CRON_SCHEDULE=0 */30 * * * *

# 每小时
SYNC_CRON_SCHEDULE=0 0 * * * *

# 每天凌晨2点
SYNC_CRON_SCHEDULE=0 0 2 * * *

# 工作日每小时
SYNC_CRON_SCHEDULE=0 0 * * * 1-5
```

### 7.3 手动同步脚本

创建 `backend/scripts/manual-sync.js`：

```javascript
require('dotenv').config();
const CrispService = require('../services/crispService');

async function manualSync() {
  console.log('🚀 开始手动同步...\n');

  const crispService = new CrispService(
    process.env.CRISP_WEBSITE_ID,
    process.env.CRISP_API_TOKEN
  );

  // 从命令行参数获取日期范围
  const args = process.argv.slice(2);
  const startDate = args[0] ? new Date(args[0]) : new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
  const endDate = args[1] ? new Date(args[1]) : new Date();

  console.log(`📅 同步时间范围: ${startDate.toISOString()} ~ ${endDate.toISOString()}\n`);

  try {
    const result = await crispService.syncConversations({
      startDate,
      endDate,
      pageSize: 50
    });

    console.log('\n✅ 同步完成！');
    console.log(`📊 统计信息:`);
    console.log(`   总计: ${result.total_synced}`);
    console.log(`   成功: ${result.success_count}`);
    console.log(`   失败: ${result.failed_count}`);

    if (result.failed_sessions.length > 0) {
      console.log(`\n❌ 失败的会话ID:`);
      result.failed_sessions.forEach(id => console.log(`   - ${id}`));
    }

    process.exit(0);
  } catch (error) {
    console.error('\n❌ 同步失败:', error.message);
    process.exit(1);
  }
}

manualSync();
```

**使用方法**：

```bash
# 同步最近7天
node scripts/manual-sync.js

# 同步指定日期范围
node scripts/manual-sync.js 2026-06-20 2026-06-27
```

---

## 8. 常见问题排查

### 8.1 Crisp API连接失败

**问题**：`401 Unauthorized` 或 `403 Forbidden`

**解决方案**：
1. 检查 `CRISP_API_TOKEN` 是否正确
2. 确认Token权限包含所需的scope
3. 验证 `CRISP_WEBSITE_ID` 是否正确

**测试命令**：
```bash
curl -X GET "https://api.crisp.chat/v1/website/{WEBSITE_ID}/conversations/1" \
  -H "Authorization: Bearer {TOKEN}" \
  -H "X-Crisp-Tier: plugin" \
  -v
```

### 8.2 数据库连接失败

**问题**：`ECONNREFUSED` 或 `password authentication failed`

**解决方案**：
```bash
# 检查PostgreSQL是否运行
pg_isready

# 启动PostgreSQL
sudo systemctl start postgresql  # Linux
brew services start postgresql   # macOS

# 测试连接
psql -U postgres -d crisp_sessions
```

### 8.3 同步速度慢

**问题**：同步100条会话需要10分钟以上

**解决方案**：
1. 减小 `page_size`（避免单次请求超时）
2. 增加请求间隔（避免触发API限流）

编辑 `backend/services/crispService.js`：
```javascript
// 在每次请求后添加延迟
await this.sleep(1000); // 1秒延迟
```

### 8.4 端口被占用

**问题**：`Error: listen EADDRINUSE: address already in use :::3001`

**解决方案**：
```bash
# 查找占用端口的进程
lsof -i :3001

# 杀死进程
kill -9 <PID>

# 或修改端口
# 编辑 backend/.env
PORT=3002
```

### 8.5 前端无法连接后端

**问题**：前端请求显示 `CORS error`

**解决方案**：

确认 `backend/server.js` 中CORS配置：
```javascript
const cors = require('cors');

app.use(cors({
  origin: ['http://localhost:5173', 'http://your-domain.com'],
  credentials: true
}));
```

### 8.6 数据同步后查询为空

**检查步骤**：

```sql
-- 1. 检查表是否有数据
SELECT COUNT(*) FROM crisp_conversations;

-- 2. 查看最近的同步日志
SELECT * FROM sync_logs ORDER BY started_at DESC LIMIT 5;

-- 3. 查看失败的会话
SELECT failed_sessions FROM sync_logs WHERE failed_count > 0;

-- 4. 手动查询某个会话
SELECT * FROM crisp_conversations WHERE session_id LIKE '%xxx%';
```

---

## 9. 部署检查清单

部署完成后，使用以下清单验证系统：

### ✅ 环境检查
- [ ] Node.js >= 16.x 已安装
- [ ] PostgreSQL >= 13.x 已安装并运行
- [ ] Git 已安装（可选）

### ✅ Crisp配置
- [ ] 已获取 Website ID
- [ ] 已生成 API Token
- [ ] Token权限包含所需scope
- [ ] API连接测试成功

### ✅ 数据库配置
- [ ] 数据库 `crisp_sessions` 已创建
- [ ] 表结构已执行（3个主表）
- [ ] 数据库连接测试成功

### ✅ 后端服务
- [ ] 依赖已安装 (`npm install`)
- [ ] `.env` 文件已配置
- [ ] 服务启动成功 (`npm start` 或 `pm2`)
- [ ] 健康检查返回正常 (`/health`)
- [ ] 可以调用Crisp API

### ✅ 数据同步
- [ ] 手动同步测试成功
- [ ] 数据成功写入数据库
- [ ] 定时同步任务已配置（可选）

### ✅ 前端服务
- [ ] 依赖已安装
- [ ] 前端启动成功
- [ ] 可以访问界面
- [ ] 可以查询到数据

### ✅ 功能测试
- [ ] 按会话ID搜索
- [ ] 按用户ID搜索
- [ ] 按时间范围筛选
- [ ] 查看会话消息
- [ ] 查看元数据
- [ ] 导出Excel功能

---

## 10. 下一步优化建议

系统部署成功后，可以考虑：

1. **性能优化**
   - 添加Redis缓存统计数据
   - 数据库查询优化（添加索引）
   - 分页性能优化

2. **功能增强**
   - 用户认证与权限管理
   - 批量操作（批量导出、批量标记）
   - 实时数据推送（WebSocket）
   - 高级搜索（全文搜索）

3. **监控告警**
   - 集成Grafana监控
   - 同步失败邮件通知
   - API调用量统计

4. **安全加固**
   - HTTPS证书配置
   - API限流
   - 敏感数据加密
   - 定期安全审计

---

## 📞 技术支持

如果遇到问题：

1. 查看本文档的[常见问题排查](#8-常见问题排查)
2. 查看系统日志：`pm2 logs crisp-backend`
3. 查看数据库日志：`tail -f /var/log/postgresql/postgresql.log`
4. 参考Crisp官方文档：https://docs.crisp.chat/

---

**文档版本**: v1.0  
**最后更新**: 2026-06-27  
**维护者**: 技术团队
