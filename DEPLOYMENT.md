# Crisp对话数据导出系统 - 部署指南

## 目录
1. [系统架构](#系统架构)
2. [前置要求](#前置要求)
3. [数据库设置](#数据库设置)
4. [后端部署](#后端部署)
5. [前端部署](#前端部署)
6. [Crisp API配置](#crisp-api配置)
7. [定时同步配置](#定时同步配置)
8. [测试与验证](#测试与验证)

---

## 系统架构

```
┌─────────────┐      HTTP      ┌─────────────┐
│   前端界面   │ ◄─────────────► │  后端API     │
│  (React +   │                 │  (Express)  │
│  Ant Design)│                 └──────┬──────┘
└─────────────┘                        │
                                       │
                                       ▼
                     ┌─────────────────────────────┐
                     │     PostgreSQL 数据库         │
                     │  - crisp_conversations      │
                     │  - conversation_audit_logs  │
                     │  - sync_logs                │
                     └─────────────────────────────┘
                                       ▲
                                       │
                                       │ API调用
                     ┌─────────────────┴─────────────────┐
                     │        Crisp API                  │
                     │  - List Conversations             │
                     │  - Get Messages                   │
                     │  - Get Conversation               │
                     │  - Get Metas                      │
                     └───────────────────────────────────┘
```

---

## 前置要求

### 软件依赖
- **Node.js**: >= 16.x
- **npm** 或 **yarn**: 最新版本
- **PostgreSQL**: >= 13.x (或 MongoDB >= 5.x)
- **Git**: 用于版本管理

### Crisp账号要求
- Crisp企业账号
- API Token（需要有读取对话权限）
- Website ID

---

## 数据库设置

### 1. 安装PostgreSQL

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
```

### 2. 创建数据库

```bash
# 连接到PostgreSQL
psql -U postgres

# 创建数据库
CREATE DATABASE crisp_export;

# 创建用户（可选）
CREATE USER crisp_user WITH PASSWORD 'your_secure_password';
GRANT ALL PRIVILEGES ON DATABASE crisp_export TO crisp_user;

# 退出
\q
```

### 3. 执行数据库脚本

```bash
cd backend/database
psql -U postgres -d crisp_export -f schema.sql
```

### 4. 验证表创建

```bash
psql -U postgres -d crisp_export

# 列出所有表
\dt

# 应该看到:
# crisp_conversations
# conversation_audit_logs
# sync_logs
```

---

## 后端部署

### 1. 安装依赖

```bash
cd backend
npm install
```

### 2. 配置环境变量

```bash
# 复制示例配置
cp .env.example .env

# 编辑.env文件
nano .env
```

配置内容：
```env
PORT=3001
NODE_ENV=production

# Crisp API配置（必须）
CRISP_WEBSITE_ID=your_website_id
CRISP_API_TOKEN=your_api_token

# 数据库配置
DATABASE_URL=postgresql://crisp_user:your_secure_password@localhost:5432/crisp_export
```

### 3. 获取Crisp API凭证

#### 步骤：
1. 登录 [Crisp Dashboard](https://app.crisp.chat/)
2. 进入 **Settings → API**
3. 生成新的 **API Token**
4. 复制 **Website ID**（在URL中可以看到）

### 4. 启动后端服务

**开发模式**:
```bash
npm run dev
```

**生产模式**:
```bash
npm start
```

### 5. 使用PM2管理进程（推荐）

```bash
# 全局安装PM2
npm install -g pm2

# 启动服务
pm2 start server.js --name crisp-backend

# 查看状态
pm2 status

# 查看日志
pm2 logs crisp-backend

# 设置开机自启
pm2 startup
pm2 save
```

### 6. 验证后端

```bash
# 健康检查
curl http://localhost:3001/health

# 应返回:
# {"status":"ok","timestamp":"2026-06-27T12:00:00.000Z"}
```

---

## 前端部署

### 1. 安装依赖

```bash
cd frontend
npm install
```

### 2. 配置API地址

创建 `frontend/.env`:
```env
VITE_API_BASE_URL=http://localhost:3001
```

**生产环境**:
```env
VITE_API_BASE_URL=https://your-domain.com/api
```

### 3. 开发模式运行

```bash
npm run dev
```

访问: http://localhost:5173

### 4. 生产构建

```bash
npm run build
```

生成的文件在 `dist/` 目录。

### 5. 部署到Nginx

**Nginx配置示例** (`/etc/nginx/sites-available/crisp-export`):
```nginx
server {
    listen 80;
    server_name your-domain.com;

    root /var/www/crisp-export/dist;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /api {
        proxy_pass http://localhost:3001;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

启用配置：
```bash
sudo ln -s /etc/nginx/sites-available/crisp-export /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

---

## Crisp API配置

### API限流说明
- Crisp API有速率限制
- 建议每次请求间隔 1-2 秒
- 批量同步时使用分页，每页50-100条

### API鉴权
在所有请求中添加：
```http
Authorization: Bearer YOUR_API_TOKEN
X-Crisp-Tier: plugin
```

### 测试API连接

```bash
# 测试列出对话
curl -X GET "https://api.crisp.chat/v1/website/{WEBSITE_ID}/conversations/1" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "X-Crisp-Tier: plugin"
```

---

## 定时同步配置

### 方法1: Node-cron（推荐）

在 `backend/server.js` 中添加：

```javascript
const cron = require('node-cron');
const CrispService = require('./services/crispService');

// 每30分钟同步一次
cron.schedule('*/30 * * * *', async () => {
  console.log('Starting scheduled sync...');
  
  const crispService = new CrispService(
    process.env.CRISP_WEBSITE_ID,
    process.env.CRISP_API_TOKEN
  );

  try {
    const result = await crispService.syncConversations({
      startDate: new Date(Date.now() - 24 * 60 * 60 * 1000), // 最近24小时
      endDate: new Date(),
      pageSize: 50
    });

    console.log('Sync completed:', result);
  } catch (error) {
    console.error('Sync failed:', error);
  }
});
```

### 方法2: 系统Cron

添加到crontab：
```bash
crontab -e

# 每30分钟执行同步脚本
*/30 * * * * /usr/bin/node /path/to/backend/scripts/sync.js >> /var/log/crisp-sync.log 2>&1
```

---

## 测试与验证

### 1. 测试数据同步

```bash
# 手动触发同步
curl -X POST http://localhost:3001/api/crisp/sync \
  -H "Content-Type: application/json" \
  -d '{
    "website_id": "YOUR_WEBSITE_ID",
    "start_date": "2026-06-20",
    "end_date": "2026-06-27",
    "page_size": 50
  }'
```

### 2. 测试查询接口

```bash
curl -X GET "http://localhost:3001/api/conversations?page=1&page_size=20"
```

### 3. 测试统计接口

```bash
curl -X GET "http://localhost:3001/api/conversations/statistics"
```

### 4. 前端功能测试清单

- [ ] 筛选表单各项字段正常输入
- [ ] 查询按钮返回正确数据
- [ ] 重置按钮清空表单
- [ ] 导出功能下载Excel文件
- [ ] 同步按钮触发数据同步
- [ ] 统计卡片显示正确数据
- [ ] 表格分页功能正常
- [ ] 查看审批记录功能可用

---

## 监控与维护

### 日志查看

**PM2日志**:
```bash
pm2 logs crisp-backend --lines 100
```

**数据库日志**:
```bash
tail -f /var/log/postgresql/postgresql-15-main.log
```

### 性能监控

```sql
-- 查看同步日志
SELECT * FROM sync_logs ORDER BY started_at DESC LIMIT 10;

-- 查看最近同步的对话数量
SELECT COUNT(*) FROM crisp_conversations
WHERE created_at >= NOW() - INTERVAL '1 day';

-- 查看统计视图
SELECT * FROM v_conversation_statistics;
```

### 备份数据库

```bash
# 自动备份脚本
pg_dump -U crisp_user crisp_export > backup_$(date +%Y%m%d).sql

# 恢复备份
psql -U crisp_user -d crisp_export < backup_20260627.sql
```

---

## 故障排查

### 问题1: API连接失败
- 检查 `.env` 中的 `CRISP_API_TOKEN` 是否正确
- 验证网络连接: `ping api.crisp.chat`
- 检查防火墙规则

### 问题2: 数据库连接错误
- 检查PostgreSQL服务: `sudo systemctl status postgresql`
- 验证连接字符串: `psql $DATABASE_URL`
- 检查用户权限

### 问题3: 前端无法访问后端
- 检查CORS配置
- 验证 `VITE_API_BASE_URL` 设置
- 检查Nginx代理配置

### 问题4: 数据同步慢
- 减少 `page_size` 参数
- 增加请求间隔时间
- 检查Crisp API限流状态

---

## 安全建议

1. **API Token安全**
   - 不要将 `.env` 文件提交到Git
   - 使用密钥管理工具（如HashiCorp Vault）

2. **数据库安全**
   - 使用强密码
   - 限制数据库访问IP
   - 定期更新PostgreSQL版本

3. **网络安全**
   - 使用HTTPS
   - 配置SSL证书（Let's Encrypt）
   - 启用防火墙

4. **访问控制**
   - 实现用户认证
   - 添加角色权限管理
   - 记录操作审计日志

---

## 联系与支持

- **Crisp API文档**: https://docs.crisp.chat/references/rest-api/v1/
- **项目仓库**: [GitHub链接]
- **技术支持**: [邮箱或Slack频道]
