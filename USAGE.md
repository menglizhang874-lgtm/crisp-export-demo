# Crisp对话数据导出系统 - 使用指南

## 快速开始

### 本地开发环境

1. **克隆项目**
```bash
git clone <repository-url>
cd crisp-export-demo
```

2. **启动后端**
```bash
cd backend
npm install
cp .env.example .env
# 编辑 .env 填入Crisp凭证
npm run dev
```

3. **启动前端**
```bash
cd frontend
npm install
npm run dev
```

4. **访问系统**
打开浏览器访问: http://localhost:5173

---

## 功能模块详解

### 1. 数据同步模块

#### 手动同步
点击界面上的 **"同步Crisp数据"** 按钮，系统将：
1. 连接到Crisp API
2. 拉取指定时间范围内的对话
3. 整合对话消息、元数据
4. 保存到本地数据库

**同步策略**：
- 首次同步：建议按周同步，避免数据量过大
- 增量同步：每30分钟自动同步最新数据
- 手动同步：用于特定时间段的数据补充

#### 同步参数配置
在后端代码中可调整：
```javascript
{
  startDate: new Date('2026-06-20'),
  endDate: new Date('2026-06-27'),
  pageSize: 50  // 每页拉取数量
}
```

---

### 2. 工单池筛选

#### 筛选字段说明

| 字段名 | 说明 | 示例 |
|--------|------|------|
| 学员UID | Crisp用户ID | 8397627 |
| 微信昵称 | 用户微信名称 | Helen Chen |
| 学员姓名 | 用户真实姓名 | SydneyHsieh |
| 平台工单编号 | 原平台（如七鱼）的工单编号 | 192983738 |
| 工单创建时间 | 工单创建的时间范围 | 2026-06-20 ~ 2026-06-27 |
| 工单结单时间 | 工单结束的时间范围 | - |
| 工单创建人 | 创建工单的客服人员 | 张硕 |
| 工单分类 | 工单类型（需手动标记） | 技术咨询 / 售后投诉 |
| 当前负责人 | 当前处理该工单的人员 | 张硕 |
| 责任人 | 最终责任归属人 | 王经理 |
| 结单状态 | 工单是否已结束 | 已结单 / 未结单 |
| 回访状态 | 是否已回访客户 | 已回访 / 未回访 |

#### 快速筛选示例

**场景1: 查询某个学员的所有工单**
```
学员UID: 8397627
点击"查询"
```

**场景2: 查询未结单的工单**
```
结单状态: 未结单
回访状态: 全部
点击"查询"
```

**场景3: 查询某个时间段内张硕创建的工单**
```
工单创建时间: 2026-06-20 ~ 2026-06-27
工单创建人: 张硕
点击"查询"
```

---

### 3. 统计数据看板

#### 统计指标说明

**24小时结单率**
- 计算公式: 在24小时内结单的工单数 / 24小时内创建的工单总数
- 用途: 衡量客服响应效率
- 目标值: ≥ 40%

**48小时结单率**
- 计算公式: 在48小时内结单的工单数 / 48小时内创建的工单总数
- 用途: 衡量问题解决速度
- 目标值: ≥ 60%

**回访率**
- 计算公式: 已回访工单数 / 总工单数
- 用途: 衡量客户满意度跟进
- 目标值: ≥ 50%

**工单数量统计**
- 工单总数: 所有工单
- 结单数量: 已结单的工单
- 未结单数量: 尚未结单的工单
- 未回访工单数量: 需要跟进的工单

---

### 4. 数据导出功能

#### 导出流程
1. 设置筛选条件（可选）
2. 点击 **"导出"** 按钮
3. 系统生成Excel文件并下载

#### 导出内容
- 工单编号
- 微信信息
- 学员UID
- 学员姓名
- 工单创建平台
- 工单创建人
- 工单创建时间
- 创建平台工单编号
- 结单状态
- 回访状态
- 当前负责人
- 消息数量
- 首次响应时间

#### Excel格式
- 文件名: `conversations_<时间戳>.xlsx`
- 工作表名: `工单数据`
- 编码: UTF-8

---

### 5. 审批记录查看

#### 功能说明
每条工单都有完整的操作记录，包括：
- 创建工单
- 更新负责人
- 更改结单状态
- 更改回访状态
- 手动编辑字段

#### 查看方法
点击表格最右侧的 **"查看审批记录"** 按钮

#### 记录内容
```
操作人: 张硕
操作类型: 创建工单
时间: 2026-06-27 19:16:12
详情: 从Crisp同步创建
```

---

## 数据字段映射关系

### Crisp API → 客服工作台

| 客服工作台字段 | Crisp API来源 | 获取路径 |
|----------------|---------------|----------|
| 工单编号 | session_id | List Conversations → session_id |
| 微信昵称 | wechat | Get Metas → wechat |
| 学员UID | student_uid | Get Metas → student_uid |
| 学员姓名 | student_name | Get Metas → student_name |
| 工单创建平台 | platform | Get Metas → platform |
| 平台工单编号 | platform_order_id | Get Metas → platform_order_id |
| 工单创建人 | assigned.nickname | Get Conversation → assigned.nickname |
| 当前负责人 | assigned.nickname | Get Conversation → assigned.nickname |
| 工单创建时间 | created_at | List Conversations → created_at |
| 结单状态 | status | Get Conversation → status |
| 消息数量 | messages.length | Get Messages → 统计 |
| 首次响应时间 | 计算 | Get Messages → 用户消息与客服首次回复的时间差 |

---

## 业务流程

### 工单生命周期

```
1. Crisp对话创建
   ↓
2. 系统自动同步 (或手动触发)
   ↓
3. 数据整合并存储到数据库
   ↓
4. 在工单池中展示
   ↓
5. 客服处理工单
   ↓
6. 更新结单状态
   ↓
7. 回访客户
   ↓
8. 更新回访状态
   ↓
9. 工单完成
```

### 同步机制

**自动同步**（推荐）:
- 每30分钟执行一次
- 只同步最近24小时的数据
- 自动更新已存在的工单

**手动同步**:
- 用于历史数据导入
- 可指定时间范围
- 适合数据修复场景

---

## API接口使用

### 1. 同步Crisp数据

**接口**: `POST /api/crisp/sync`

**请求**:
```json
{
  "website_id": "website_xxx",
  "start_date": "2026-06-20",
  "end_date": "2026-06-27",
  "page_size": 50
}
```

**响应**:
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

### 2. 查询工单

**接口**: `GET /api/conversations`

**参数**:
```
?student_uid=8397627
&page=1
&page_size=20
&sort_by=created_at
&sort_order=desc
```

### 3. 获取统计数据

**接口**: `GET /api/conversations/statistics`

**响应**:
```json
{
  "code": 0,
  "data": {
    "total_count": 353,
    "resolved_count": 314,
    "unresolved_count": 39,
    "response_rate": "45.89%",
    "resolution_rate_24h": "40.79%",
    "resolution_rate_48h": "60.34%"
  }
}
```

---

## 扩展功能建议

### 已实现
- ✅ 数据同步
- ✅ 筛选查询
- ✅ 统计报表
- ✅ 数据导出
- ✅ 审批记录

### 待开发
- [ ] 工单分类自动标记（基于关键词或AI）
- [ ] 自动回访提醒
- [ ] 客服绩效统计
- [ ] 实时推送通知
- [ ] 工单优先级管理
- [ ] 批量操作功能
- [ ] 高级报表（按天/周/月）
- [ ] 与企业微信集成

---

## 常见问题

### Q1: 同步数据失败怎么办？
**A**: 
1. 检查 `.env` 中的Crisp API凭证
2. 查看后端日志: `pm2 logs crisp-backend`
3. 手动测试API: `curl -H "Authorization: Bearer TOKEN" https://api.crisp.chat/v1/website/{WEBSITE_ID}/conversations/1`

### Q2: 如何清空所有数据重新同步？
**A**: 
```sql
TRUNCATE TABLE crisp_conversations CASCADE;
TRUNCATE TABLE conversation_audit_logs CASCADE;
TRUNCATE TABLE sync_logs CASCADE;
```

### Q3: 导出的Excel为什么是乱码？
**A**: Excel打开CSV时可能编码错误，本系统导出的是 `.xlsx` 格式，无此问题。

### Q4: 如何修改同步频率？
**A**: 修改 `backend/server.js` 中的cron表达式:
```javascript
cron.schedule('*/30 * * * *', ...)  // 每30分钟
// 改为
cron.schedule('0 * * * *', ...)     // 每小时
```

### Q5: 如何添加自定义字段？
**A**:
1. 修改数据库表: `ALTER TABLE crisp_conversations ADD COLUMN custom_field VARCHAR(100);`
2. 修改后端模型和接口
3. 修改前端表格列配置

---

## 最佳实践

1. **数据同步**
   - 首次同步建议分批进行（按周）
   - 生产环境使用增量同步
   - 定期检查同步日志

2. **性能优化**
   - 对常用筛选字段添加索引
   - 大数据量时启用分页
   - 使用缓存减少数据库查询

3. **数据安全**
   - 定期备份数据库
   - 限制API访问权限
   - 敏感字段加密存储

4. **用户体验**
   - 保存常用筛选条件
   - 提供快捷筛选按钮
   - 展示加载状态提示

---

## 技术支持

如有问题，请联系：
- 技术负责人: [姓名]
- 邮箱: [email]
- Slack频道: #crisp-export-support
