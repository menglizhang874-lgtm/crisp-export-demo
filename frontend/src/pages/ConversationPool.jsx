import React, { useState, useEffect } from 'react';
import {
  Form,
  Input,
  Select,
  DatePicker,
  Button,
  Table,
  Space,
  Card,
  Row,
  Col,
  Statistic,
  message,
  Tag,
  Tooltip
} from 'antd';
import {
  SearchOutlined,
  ReloadOutlined,
  ExportOutlined,
  SyncOutlined,
  EyeOutlined
} from '@ant-design/icons';
import dayjs from 'dayjs';
import './ConversationPool.css';

const { RangePicker } = DatePicker;
const { Option } = Select;

const ConversationPool = () => {
  const [form] = Form.useForm();
  const [loading, setLoading] = useState(false);
  const [syncing, setSyncing] = useState(false);
  const [dataSource, setDataSource] = useState([]);
  const [pagination, setPagination] = useState({
    current: 1,
    pageSize: 20,
    total: 0
  });
  const [statistics, setStatistics] = useState({
    total_count: 353,
    resolved_count: 314,
    unresolved_count: 39,
    response_rate: '45.89%',
    resolution_rate_24h: '40.79%',
    resolution_rate_48h: '60.34%',
    unresolved_24h: 144,
    unresolved_48h: 213,
    no_response_count: 191
  });

  // Mock数据 - 实际应从API获取
  const mockData = [
    {
      id: 1,
      work_order_number: '462',
      wechat_nickname: 'Helen Chen',
      student_uid: '8397627',
      student_name: 'SydneyHsieh',
      platform: '七鱼后台',
      creator_name: '张硕',
      created_at: '2026-06-27 19:16:12',
      platform_order_id: '192983738',
      result_status: '已结单',
      response_status: '未回访',
      person_in_charge: '张硕',
      message_count: 15,
      first_response_time: 120
    },
    {
      id: 2,
      work_order_number: '461',
      wechat_nickname: 'Ciao',
      student_uid: '8401127',
      student_name: 'YorkZhao',
      platform: '七鱼后台',
      creator_name: '张硕',
      created_at: '2026-06-27 17:48:54',
      platform_order_id: '192974979',
      result_status: '未结单',
      response_status: '未回访',
      person_in_charge: '张硕',
      message_count: 8,
      first_response_time: 300
    },
    {
      id: 3,
      work_order_number: '460',
      wechat_nickname: 'Cui',
      student_uid: '8368707',
      student_name: 'YixinCheng',
      platform: '七鱼后台',
      creator_name: '王钰杰',
      created_at: '2026-06-27 15:42:40',
      platform_order_id: '192966133',
      result_status: '已结单',
      response_status: '已回访',
      person_in_charge: '王钰杰',
      message_count: 22,
      first_response_time: 60
    }
  ];

  useEffect(() => {
    fetchData();
    fetchStatistics();
  }, []);

  const fetchData = async (params = {}) => {
    setLoading(true);
    try {
      // 实际应调用: const response = await axios.get('/api/conversations', { params });
      // 模拟延迟
      setTimeout(() => {
        setDataSource(mockData);
        setPagination({ ...pagination, total: 353 });
        setLoading(false);
      }, 500);
    } catch (error) {
      message.error('获取数据失败');
      setLoading(false);
    }
  };

  const fetchStatistics = async () => {
    // 实际应调用: const response = await axios.get('/api/conversations/statistics');
    // Mock数据已在state中初始化
  };

  const handleSearch = () => {
    const values = form.getFieldsValue();
    const params = {
      ...values,
      page: 1,
      page_size: pagination.pageSize
    };
    fetchData(params);
  };

  const handleReset = () => {
    form.resetFields();
    fetchData({ page: 1, page_size: pagination.pageSize });
  };

  const handleSync = async () => {
    setSyncing(true);
    try {
      // 实际应调用: await axios.post('/api/crisp/sync', {...});
      setTimeout(() => {
        message.success('数据同步成功');
        setSyncing(false);
        fetchData();
        fetchStatistics();
      }, 2000);
    } catch (error) {
      message.error('数据同步失败');
      setSyncing(false);
    }
  };

  const handleExport = async () => {
    const values = form.getFieldsValue();
    try {
      // 实际应调用: window.location.href = `/api/conversations/export?${queryString}`;
      message.success('导出任务已提交');
    } catch (error) {
      message.error('导出失败');
    }
  };

  const handleViewAuditLog = (record) => {
    // 打开审批记录模态框
    message.info(`查看工单 ${record.work_order_number} 的审批记录`);
  };

  const columns = [
    {
      title: '工单编号',
      dataIndex: 'work_order_number',
      key: 'work_order_number',
      width: 100,
      fixed: 'left'
    },
    {
      title: '微信信息',
      dataIndex: 'wechat_nickname',
      key: 'wechat_nickname',
      width: 120
    },
    {
      title: '学员UID',
      dataIndex: 'student_uid',
      key: 'student_uid',
      width: 100
    },
    {
      title: '学员姓名',
      dataIndex: 'student_name',
      key: 'student_name',
      width: 120
    },
    {
      title: '工单创建平台',
      dataIndex: 'platform',
      key: 'platform',
      width: 120
    },
    {
      title: '工单创建人',
      dataIndex: 'creator_name',
      key: 'creator_name',
      width: 100
    },
    {
      title: '工单创建时间',
      dataIndex: 'created_at',
      key: 'created_at',
      width: 160
    },
    {
      title: '创建平台工单编号',
      dataIndex: 'platform_order_id',
      key: 'platform_order_id',
      width: 150
    },
    {
      title: '结单状态',
      dataIndex: 'result_status',
      key: 'result_status',
      width: 100,
      render: (status) => (
        <Tag color={status === '已结单' ? 'green' : 'orange'}>
          {status}
        </Tag>
      )
    },
    {
      title: '回访状态',
      dataIndex: 'response_status',
      key: 'response_status',
      width: 100,
      render: (status) => (
        <Tag color={status === '已回访' ? 'blue' : 'default'}>
          {status}
        </Tag>
      )
    },
    {
      title: '当前负责人',
      dataIndex: 'person_in_charge',
      key: 'person_in_charge',
      width: 100
    },
    {
      title: '消息数',
      dataIndex: 'message_count',
      key: 'message_count',
      width: 80,
      align: 'center'
    },
    {
      title: '首次响应(秒)',
      dataIndex: 'first_response_time',
      key: 'first_response_time',
      width: 120,
      align: 'center'
    },
    {
      title: '操作',
      key: 'action',
      width: 120,
      fixed: 'right',
      render: (_, record) => (
        <Space size="small">
          <Tooltip title="查看审批记录">
            <Button
              type="link"
              size="small"
              icon={<EyeOutlined />}
              onClick={() => handleViewAuditLog(record)}
            >
              查看
            </Button>
          </Tooltip>
        </Space>
      )
    }
  ];

  return (
    <div className="conversation-pool-container">
      {/* 统计卡片区 */}
      <Row gutter={16} style={{ marginBottom: 24 }}>
        <Col span={8}>
          <Card>
            <Statistic
              title="24小时结单率"
              value={statistics.resolution_rate_24h}
              valueStyle={{ color: '#3f8600' }}
            />
            <div style={{ marginTop: 8, fontSize: 12, color: '#666' }}>
              24小时结单数量: {statistics.unresolved_24h}
            </div>
          </Card>
        </Col>
        <Col span={8}>
          <Card>
            <Statistic
              title="48小时结单率"
              value={statistics.resolution_rate_48h}
              valueStyle={{ color: '#1890ff' }}
            />
            <div style={{ marginTop: 8, fontSize: 12, color: '#666' }}>
              48小时结单数量: {statistics.unresolved_48h}
            </div>
          </Card>
        </Col>
        <Col span={8}>
          <Card>
            <Statistic
              title="回访率"
              value={statistics.response_rate}
              valueStyle={{ color: '#cf1322' }}
            />
            <div style={{ marginTop: 8, fontSize: 12, color: '#666' }}>
              未回访工单数量: {statistics.no_response_count}
            </div>
          </Card>
        </Col>
      </Row>

      {/* 统计数据行 */}
      <Card style={{ marginBottom: 16 }}>
        <Space size="large">
          <span>工单数量: <strong>{statistics.total_count}</strong></span>
          <span>结单数量: <strong>{statistics.resolved_count}</strong></span>
          <span>未结单数量: <strong>{statistics.unresolved_count}</strong></span>
          <span>24小时结单数量: <strong>{statistics.unresolved_24h}</strong></span>
          <span>48小时结单数量: <strong>{statistics.unresolved_48h}</strong></span>
          <span>未回访工单数量: <strong>{statistics.no_response_count}</strong></span>
        </Space>
      </Card>

      {/* 筛选表单 */}
      <Card title="工单池" style={{ marginBottom: 16 }}>
        <Form form={form} layout="inline" style={{ marginBottom: 16 }}>
          <Row gutter={[16, 16]} style={{ width: '100%' }}>
            <Col span={6}>
              <Form.Item name="student_uid" label="学员UID" style={{ width: '100%' }}>
                <Input placeholder="请输入UID" />
              </Form.Item>
            </Col>
            <Col span={6}>
              <Form.Item name="wechat_nickname" label="微信昵称" style={{ width: '100%' }}>
                <Input placeholder="请输入微信昵称" />
              </Form.Item>
            </Col>
            <Col span={6}>
              <Form.Item name="student_name" label="学员姓名" style={{ width: '100%' }}>
                <Input placeholder="姓名" />
              </Form.Item>
            </Col>
            <Col span={6}>
              <Form.Item name="platform_order_id" label="平台工单编号" style={{ width: '100%' }}>
                <Input placeholder="请输入编号" />
              </Form.Item>
            </Col>

            <Col span={10}>
              <Form.Item name="created_at_range" label="工单创建时间" style={{ width: '100%' }}>
                <RangePicker
                  showTime
                  format="YYYY-MM-DD HH:mm"
                  placeholder={['开始日期', '结束日期']}
                  style={{ width: '100%' }}
                />
              </Form.Item>
            </Col>
            <Col span={10}>
              <Form.Item name="result_at_range" label="工单结单时间" style={{ width: '100%' }}>
                <RangePicker
                  showTime
                  format="YYYY-MM-DD HH:mm"
                  placeholder={['开始日期', '结束日期']}
                  style={{ width: '100%' }}
                />
              </Form.Item>
            </Col>
            <Col span={4}></Col>

            <Col span={6}>
              <Form.Item name="creator_name" label="工单创建人" style={{ width: '100%' }}>
                <Select placeholder="请选择" allowClear>
                  <Option value="张硕">张硕</Option>
                  <Option value="王钰杰">王钰杰</Option>
                  <Option value="杨明雪">杨明雪</Option>
                  <Option value="Luo Shiqi">Luo Shiqi</Option>
                </Select>
              </Form.Item>
            </Col>
            <Col span={6}>
              <Form.Item name="work_order_type" label="工单分类" style={{ width: '100%' }}>
                <Select placeholder="请选择" allowClear>
                  <Option value="技术咨询">技术咨询</Option>
                  <Option value="售后投诉">售后投诉</Option>
                  <Option value="账号问题">账号问题</Option>
                </Select>
              </Form.Item>
            </Col>
            <Col span={6}>
              <Form.Item name="person_in_charge" label="当前负责人" style={{ width: '100%' }}>
                <Select placeholder="请选择" allowClear>
                  <Option value="张硕">张硕</Option>
                  <Option value="王钰杰">王钰杰</Option>
                </Select>
              </Form.Item>
            </Col>
            <Col span={6}>
              <Form.Item name="responsible_person" label="责任人" style={{ width: '100%' }}>
                <Select placeholder="请选择" allowClear>
                  <Option value="王经理">王经理</Option>
                  <Option value="李主管">李主管</Option>
                </Select>
              </Form.Item>
            </Col>

            <Col span={6}>
              <Form.Item name="result_status" label="结单状态" style={{ width: '100%' }}>
                <Select placeholder="全部" defaultValue="all">
                  <Option value="all">全部</Option>
                  <Option value="resolved">已结单</Option>
                  <Option value="unresolved">未结单</Option>
                </Select>
              </Form.Item>
            </Col>
            <Col span={6}>
              <Form.Item name="response_status" label="回访状态" style={{ width: '100%' }}>
                <Select placeholder="全部" defaultValue="all">
                  <Option value="all">全部</Option>
                  <Option value="responded">已回访</Option>
                  <Option value="not_responded">未回访</Option>
                </Select>
              </Form.Item>
            </Col>
          </Row>
        </Form>

        <Space style={{ marginBottom: 16 }}>
          <Button type="default" onClick={handleReset}>
            重置
          </Button>
          <Button type="primary" icon={<SearchOutlined />} onClick={handleSearch}>
            查询
          </Button>
          <Button icon={<ExportOutlined />} onClick={handleExport}>
            导出
          </Button>
          <Button
            icon={<SyncOutlined />}
            onClick={handleSync}
            loading={syncing}
          >
            同步Crisp数据
          </Button>
        </Space>

        {/* 数据表格 */}
        <Table
          columns={columns}
          dataSource={dataSource}
          loading={loading}
          rowKey="id"
          pagination={{
            ...pagination,
            showSizeChanger: true,
            showQuickJumper: true,
            showTotal: (total) => `共 ${total} 条记录`
          }}
          scroll={{ x: 1800 }}
        />
      </Card>
    </div>
  );
};

export default ConversationPool;
