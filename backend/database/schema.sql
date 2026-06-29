-- Crisp对话数据表
CREATE TABLE crisp_conversations (
    id BIGSERIAL PRIMARY KEY,
    session_id VARCHAR(100) UNIQUE NOT NULL,
    website_id VARCHAR(100) NOT NULL,
    work_order_number VARCHAR(50),

    -- 用户信息
    wechat_nickname VARCHAR(100),
    student_uid VARCHAR(50),
    student_name VARCHAR(100),

    -- 平台信息
    platform VARCHAR(50),
    platform_order_id VARCHAR(100),

    -- 负责人信息
    creator_name VARCHAR(100),
    person_in_charge VARCHAR(100),
    responsible_person VARCHAR(100),

    -- 时间字段
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL,
    last_message_at TIMESTAMP,

    -- 状态字段
    result_status VARCHAR(20) DEFAULT '未结单',
    response_status VARCHAR(20) DEFAULT '未回访',

    -- 统计字段
    message_count INTEGER DEFAULT 0,
    first_response_time INTEGER DEFAULT 0,

    -- 原始数据
    raw_metadata JSONB,

    -- 索引字段
    created_by_system VARCHAR(50) DEFAULT 'crisp',

    CONSTRAINT check_result_status CHECK (result_status IN ('已结单', '未结单')),
    CONSTRAINT check_response_status CHECK (response_status IN ('已回访', '未回访'))
);

-- 创建索引
CREATE INDEX idx_student_uid ON crisp_conversations(student_uid);
CREATE INDEX idx_platform_order_id ON crisp_conversations(platform_order_id);
CREATE INDEX idx_created_at ON crisp_conversations(created_at DESC);
CREATE INDEX idx_result_status ON crisp_conversations(result_status);
CREATE INDEX idx_response_status ON crisp_conversations(response_status);
CREATE INDEX idx_creator_name ON crisp_conversations(creator_name);
CREATE INDEX idx_person_in_charge ON crisp_conversations(person_in_charge);
CREATE INDEX idx_wechat_nickname ON crisp_conversations(wechat_nickname);
CREATE INDEX idx_student_name ON crisp_conversations(student_name);

-- 审批记录表
CREATE TABLE conversation_audit_logs (
    id BIGSERIAL PRIMARY KEY,
    conversation_id BIGINT NOT NULL REFERENCES crisp_conversations(id) ON DELETE CASCADE,
    operator VARCHAR(100) NOT NULL,
    action VARCHAR(50) NOT NULL,
    details TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_conversation FOREIGN KEY (conversation_id)
        REFERENCES crisp_conversations(id) ON DELETE CASCADE
);

CREATE INDEX idx_audit_conversation_id ON conversation_audit_logs(conversation_id);
CREATE INDEX idx_audit_timestamp ON conversation_audit_logs(timestamp DESC);

-- 同步日志表
CREATE TABLE sync_logs (
    id BIGSERIAL PRIMARY KEY,
    sync_type VARCHAR(50) NOT NULL,  -- 'manual' 或 'scheduled'
    start_date DATE,
    end_date DATE,
    total_synced INTEGER DEFAULT 0,
    success_count INTEGER DEFAULT 0,
    failed_count INTEGER DEFAULT 0,
    failed_sessions JSONB,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,
    status VARCHAR(20) DEFAULT 'running',  -- 'running', 'completed', 'failed'
    error_message TEXT
);

CREATE INDEX idx_sync_started_at ON sync_logs(started_at DESC);
CREATE INDEX idx_sync_status ON sync_logs(status);

-- 视图：24小时结单统计
CREATE VIEW v_resolution_24h AS
SELECT
    COUNT(*) FILTER (WHERE result_status = '已结单'
        AND updated_at - created_at <= INTERVAL '24 hours') AS resolved_24h,
    COUNT(*) FILTER (WHERE created_at >= NOW() - INTERVAL '24 hours') AS total_24h,
    ROUND(
        COUNT(*) FILTER (WHERE result_status = '已结单'
            AND updated_at - created_at <= INTERVAL '24 hours')::NUMERIC
        / NULLIF(COUNT(*) FILTER (WHERE created_at >= NOW() - INTERVAL '24 hours'), 0) * 100,
        2
    ) AS resolution_rate_24h
FROM crisp_conversations;

-- 视图：48小时结单统计
CREATE VIEW v_resolution_48h AS
SELECT
    COUNT(*) FILTER (WHERE result_status = '已结单'
        AND updated_at - created_at <= INTERVAL '48 hours') AS resolved_48h,
    COUNT(*) FILTER (WHERE created_at >= NOW() - INTERVAL '48 hours') AS total_48h,
    ROUND(
        COUNT(*) FILTER (WHERE result_status = '已结单'
            AND updated_at - created_at <= INTERVAL '48 hours')::NUMERIC
        / NULLIF(COUNT(*) FILTER (WHERE created_at >= NOW() - INTERVAL '48 hours'), 0) * 100,
        2
    ) AS resolution_rate_48h
FROM crisp_conversations;

-- 视图：综合统计
CREATE VIEW v_conversation_statistics AS
SELECT
    COUNT(*) AS total_count,
    COUNT(*) FILTER (WHERE result_status = '已结单') AS resolved_count,
    COUNT(*) FILTER (WHERE result_status = '未结单') AS unresolved_count,
    COUNT(*) FILTER (WHERE response_status = '已回访') AS responded_count,
    COUNT(*) FILTER (WHERE response_status = '未回访') AS no_response_count,
    ROUND(
        COUNT(*) FILTER (WHERE response_status = '已回访')::NUMERIC
        / NULLIF(COUNT(*), 0) * 100,
        2
    ) AS response_rate
FROM crisp_conversations;

-- 插入示例数据的函数
CREATE OR REPLACE FUNCTION insert_sample_data()
RETURNS VOID AS $$
BEGIN
    INSERT INTO crisp_conversations (
        session_id, website_id, work_order_number,
        wechat_nickname, student_uid, student_name,
        platform, platform_order_id, creator_name,
        person_in_charge, created_at, updated_at,
        result_status, response_status, message_count,
        first_response_time, raw_metadata
    ) VALUES
    (
        'session_001', 'website_xxx', '462',
        'Helen Chen', '8397627', 'SydneyHsieh',
        '七鱼后台', '192983738', '张硕',
        '张硕', '2026-06-27 19:16:12', '2026-06-27 20:00:00',
        '已结单', '未回访', 15, 120,
        '{"custom_field": "value"}'::jsonb
    ),
    (
        'session_002', 'website_xxx', '461',
        'Ciao', '8401127', 'YorkZhao',
        '七鱼后台', '192974979', '张硕',
        '张硕', '2026-06-27 17:48:54', '2026-06-27 18:30:00',
        '未结单', '未回访', 8, 300,
        '{"custom_field": "value"}'::jsonb
    );
END;
$$ LANGUAGE plpgsql;

-- 可选：插入示例数据
-- SELECT insert_sample_data();

COMMENT ON TABLE crisp_conversations IS 'Crisp对话数据主表';
COMMENT ON TABLE conversation_audit_logs IS '工单操作审批记录';
COMMENT ON TABLE sync_logs IS '数据同步日志';
