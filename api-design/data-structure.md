# Crisp 数据整合接口设计

## 1. Crisp API 数据源

### 1.1 列出对话 (List Conversations)
**API**: `GET https://api.crisp.chat/v1/website/{website_id}/conversations/{page_number}`

**返回字段**（关键）:
```json
{
  "session_id": "session_xxx",
  "created_at": 1719475572000,
  "updated_at": 1719475600000,
  "status": "unresolved",
  "is_verified": true,
  "segments": ["support", "vip"]
}
```

### 1.2 获取对话消息 (Get Messages)
**API**: `GET https://api.crisp.chat/v1/website/{website_id}/conversation/{session_id}/messages`

**返回字段**:
```json
{
  "messages": [
    {
      "message_id": "msg_xxx",
      "from": "operator", // 或 "user"
      "timestamp": 1719475580000,
      "content": "Hello, how can I help?",
      "type": "text"
    }
  ]
}
```

### 1.3 获取对话详情 (Get Conversation)
**API**: `GET https://api.crisp.chat/v1/website/{website_id}/conversation/{session_id}`

**返回字段**:
```json
{
  "session_id": "session_xxx",
  "website_id": "website_xxx",
  "people": {
    "user": {
      "nickname": "Helen Chen",
      "email": "helen@example.com",
      "user_id": "8397627"
    }
  },
  "status": "resolved",
  "assigned": {
    "user_id": "operator_123",
    "nickname": "张硕"
  }
}
```

### 1.4 获取对话元数据 (Get Conversation Metas)
**API**: `GET https://api.crisp.chat/v1/website/{website_id}/conversation/{session_id}/meta`

**返回字段**:
```json
{
  "data": {
    "platform": "七鱼后台",
    "student_uid": "8397627",
    "student_name": "SydneyHsieh",
    "wechat": "Helen Chen",
    "platform_order_id": "192983738",
    "custom_field_1": "value1"
  }
}
```

---

## 2. 整合后的数据模型

### 2.1 数据库表设计

#### 表名: `crisp_conversations`

| 字段名 | 类型 | 说明 | 来源API |
|--------|------|------|---------|
| id | BIGINT | 自增主键 | - |
| session_id | VARCHAR(100) | Crisp会话ID（唯一） | List Conversations |
| website_id | VARCHAR(100) | 网站ID | Get Conversation |
| work_order_number | VARCHAR(50) | 工单编号（自生成或对应平台） | 整合生成 |
| wechat_nickname | VARCHAR(100) | 微信昵称 | Get Metas |
| student_uid | VARCHAR(50) | 学员UID | Get Metas |
| student_name | VARCHAR(100) | 学员姓名 | Get Metas |
| platform | VARCHAR(50) | 工单创建平台 | Get Metas |
| platform_order_id | VARCHAR(100) | 创建平台工单编号 | Get Metas |
| creator_name | VARCHAR(100) | 工单创建人 | Get Conversation (assigned.nickname) |
| created_at | TIMESTAMP | 工单创建时间 | List Conversations |
| result_status | VARCHAR(20) | 结单状态 (已结单/未结单) | Get Conversation (status) |
| response_status | VARCHAR(20) | 回访状态 | 扩展字段 |
| person_in_charge | VARCHAR(100) | 当前负责人 | Get Conversation (assigned) |
| responsible_person | VARCHAR(100) | 责任人 | 扩展字段 |
| message_count | INT | 消息数量 | Get Messages (统计) |
| first_response_time | INT | 首次响应时长(秒) | Get Messages (计算) |
| last_message_at | TIMESTAMP | 最后消息时间 | Get Messages |
| updated_at | TIMESTAMP | 更新时间 | List Conversations |
| raw_metadata | JSON | 原始元数据(完整保存) | Get Metas |

---

## 3. 后端接口设计

### 3.1 数据同步接口

#### POST /api/crisp/sync
**功能**: 从Crisp批量拉取并整合数据

**请求参数**:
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

**处理流程**:
1. 调用 List Conversations 获取会话列表
2. 遍历每个 session_id:
   - 并行调用 Get Messages、Get Conversation、Get Metas
   - 数据整合与映射
   - 存储到数据库
3. 返回同步结果

---

### 3.2 查询接口

#### GET /api/conversations
**功能**: 查询工单池数据（支持筛选）

**请求参数**:
```json
{
  "work_order_number": "462",
  "student_uid": "8397627",
  "wechat_nickname": "Helen Chen",
  "student_name": "SydneyHsieh",
  "platform_order_id": "192983738",
  "creator_name": "张硕",
  "created_at_start": "2026-06-20",
  "created_at_end": "2026-06-27",
  "result_status": "已结单", // 已结单/未结单/全部
  "response_status": "已回访", // 已回访/未回访/全部
  "person_in_charge": "张硕",
  "responsible_person": "王经理",
  "page": 1,
  "page_size": 20,
  "sort_by": "created_at", // created_at, updated_at, message_count
  "sort_order": "desc" // asc, desc
}
```

**响应**:
```json
{
  "code": 0,
  "data": {
    "total": 353,
    "list": [
      {
        "id": 1,
        "work_order_number": "462",
        "wechat_nickname": "Helen Chen",
        "student_uid": "8397627",
        "student_name": "SydneyHsieh",
        "platform": "七鱼后台",
        "creator_name": "张硕",
        "created_at": "2026-06-27 19:16:12",
        "platform_order_id": "192983738",
        "result_status": "已结单",
        "response_status": "未回访",
        "person_in_charge": "张硕",
        "message_count": 15,
        "first_response_time": 120
      }
    ],
    "page": 1,
    "page_size": 20
  }
}
```

---

### 3.3 统计接口

#### GET /api/conversations/statistics
**功能**: 获取工单池统计数据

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
    "resolution_rate_48h": "60.34%",
    "unresolved_24h": 144,
    "unresolved_48h": 213,
    "no_response_count": 191
  }
}
```

---

### 3.4 导出接口

#### POST /api/conversations/export
**功能**: 导出工单数据（Excel）

**请求参数**: 同查询接口的筛选参数

**响应**: 文件流（Excel）

---

### 3.5 查看审批记录接口

#### GET /api/conversations/{id}/audit-logs
**功能**: 查看单条工单的操作记录

**响应**:
```json
{
  "code": 0,
  "data": [
    {
      "operator": "张硕",
      "action": "创建工单",
      "timestamp": "2026-06-27 19:16:12",
      "details": "从Crisp同步创建"
    },
    {
      "operator": "王经理",
      "action": "更新负责人",
      "timestamp": "2026-06-27 20:30:00",
      "details": "从'张硕'变更为'李四'"
    }
  ]
}
```

---

## 4. 字段映射规则

| 客服工作台字段 | Crisp API 来源 | 映射逻辑 |
|----------------|----------------|----------|
| 工单编号 | 自生成或 session_id | 取session_id后三位或自增 |
| 微信昵称 | Get Metas → wechat | 直接映射 |
| 学员UID | Get Metas → student_uid | 直接映射 |
| 学员姓名 | Get Metas → student_name | 直接映射 |
| 工单创建平台 | Get Metas → platform | 直接映射 |
| 工单创建人 | Get Conversation → assigned.nickname | 直接映射 |
| 工单创建时间 | List Conversations → created_at | 时间戳转换 |
| 创建平台工单编号 | Get Metas → platform_order_id | 直接映射 |
| 结单状态 | Get Conversation → status | resolved → 已结单<br>unresolved → 未结单 |
| 回访状态 | 扩展字段 | 需手动标记或规则判断 |

---

## 5. 数据同步策略

### 5.1 初次同步
- 批量拉取历史数据（按时间范围分页）
- 建议每次拉取 50-100 条对话
- 使用队列处理，避免API限流

### 5.2 增量同步
- 定时任务（如每30分钟）拉取最新对话
- 根据 `updated_at` 字段判断是否更新

### 5.3 错误处理
- API调用失败重试机制（最多3次）
- 记录失败的 session_id 到日志
- 提供手动重新同步接口

---

## 6. 扩展字段设计

为满足业务需求，以下字段需在系统内部管理：

| 字段 | 说明 | 操作方式 |
|------|------|----------|
| 回访状态 | 已回访/未回访 | 手动标记或规则触发 |
| 责任人 | 非当前负责人的责任归属 | 手动分配 |
| 工单分类 | 如"技术咨询"/"售后投诉" | 手动标记或AI分类 |
| 优先级 | 高/中/低 | 根据规则自动设置 |
