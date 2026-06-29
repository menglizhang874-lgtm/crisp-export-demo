const express = require('express');
const router = express.Router();
const CrispService = require('../services/crispService');
const XLSX = require('xlsx');

// 初始化Crisp服务（实际应从环境变量读取）
const crispService = new CrispService(
  process.env.CRISP_WEBSITE_ID,
  process.env.CRISP_API_TOKEN
);

/**
 * POST /api/crisp/sync
 * 从Crisp同步数据
 */
router.post('/crisp/sync', async (req, res) => {
  try {
    const {
      website_id,
      start_date,
      end_date,
      page_size = 50
    } = req.body;

    if (!start_date || !end_date) {
      return res.status(400).json({
        code: 1,
        message: '请提供开始和结束日期'
      });
    }

    const startDate = new Date(start_date);
    const endDate = new Date(end_date);

    const results = await crispService.syncConversations({
      startDate,
      endDate,
      pageSize: page_size
    });

    res.json({
      code: 0,
      message: '同步成功',
      data: results
    });
  } catch (error) {
    console.error('Sync error:', error);
    res.status(500).json({
      code: 1,
      message: '同步失败',
      error: error.message
    });
  }
});

/**
 * GET /api/conversations
 * 查询工单池数据
 */
router.get('/conversations', async (req, res) => {
  try {
    const {
      work_order_number,
      student_uid,
      wechat_nickname,
      student_name,
      platform_order_id,
      creator_name,
      created_at_start,
      created_at_end,
      result_status,
      response_status,
      person_in_charge,
      responsible_person,
      page = 1,
      page_size = 20,
      sort_by = 'created_at',
      sort_order = 'desc'
    } = req.query;

    // 构建查询条件
    const filters = {};
    if (work_order_number) filters.work_order_number = work_order_number;
    if (student_uid) filters.student_uid = student_uid;
    if (wechat_nickname) filters.wechat_nickname = { $like: `%${wechat_nickname}%` };
    if (student_name) filters.student_name = { $like: `%${student_name}%` };
    if (platform_order_id) filters.platform_order_id = platform_order_id;
    if (creator_name) filters.creator_name = creator_name;
    if (person_in_charge) filters.person_in_charge = person_in_charge;
    if (responsible_person) filters.responsible_person = responsible_person;

    if (result_status && result_status !== 'all') {
      filters.result_status = result_status === 'resolved' ? '已结单' : '未结单';
    }

    if (response_status && response_status !== 'all') {
      filters.response_status = response_status === 'responded' ? '已回访' : '未回访';
    }

    if (created_at_start && created_at_end) {
      filters.created_at = {
        $between: [new Date(created_at_start), new Date(created_at_end)]
      };
    }

    // 这里应该查询数据库
    // const { rows, count } = await database.findAndCountAll({
    //   where: filters,
    //   limit: parseInt(page_size),
    //   offset: (parseInt(page) - 1) * parseInt(page_size),
    //   order: [[sort_by, sort_order.toUpperCase()]]
    // });

    // Mock数据返回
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
      }
    ];

    res.json({
      code: 0,
      data: {
        total: 353,
        list: mockData,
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

/**
 * GET /api/conversations/statistics
 * 获取统计数据
 */
router.get('/conversations/statistics', async (req, res) => {
  try {
    // 这里应该查询数据库统计
    // const stats = await database.getStatistics();

    const mockStats = {
      total_count: 353,
      resolved_count: 314,
      unresolved_count: 39,
      response_rate: '45.89%',
      resolution_rate_24h: '40.79%',
      resolution_rate_48h: '60.34%',
      unresolved_24h: 144,
      unresolved_48h: 213,
      no_response_count: 191
    };

    res.json({
      code: 0,
      data: mockStats
    });
  } catch (error) {
    console.error('Statistics error:', error);
    res.status(500).json({
      code: 1,
      message: '获取统计数据失败',
      error: error.message
    });
  }
});

/**
 * POST /api/conversations/export
 * 导出工单数据为Excel
 */
router.post('/conversations/export', async (req, res) => {
  try {
    const filters = req.body;

    // 查询数据（不分页，获取全部符合条件的数据）
    // const data = await database.findAll({ where: filters });

    // Mock数据
    const data = [
      {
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
      }
    ];

    // 创建工作簿
    const worksheet = XLSX.utils.json_to_sheet(data);
    const workbook = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(workbook, worksheet, '工单数据');

    // 生成Buffer
    const buffer = XLSX.write(workbook, { type: 'buffer', bookType: 'xlsx' });

    // 设置响应头
    res.setHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    res.setHeader('Content-Disposition', `attachment; filename=conversations_${Date.now()}.xlsx`);

    res.send(buffer);
  } catch (error) {
    console.error('Export error:', error);
    res.status(500).json({
      code: 1,
      message: '导出失败',
      error: error.message
    });
  }
});

/**
 * GET /api/conversations/:id/audit-logs
 * 获取工单审批记录
 */
router.get('/conversations/:id/audit-logs', async (req, res) => {
  try {
    const { id } = req.params;

    // 查询审批记录
    // const logs = await database.getAuditLogs(id);

    const mockLogs = [
      {
        operator: '张硕',
        action: '创建工单',
        timestamp: '2026-06-27 19:16:12',
        details: '从Crisp同步创建'
      },
      {
        operator: '王经理',
        action: '更新负责人',
        timestamp: '2026-06-27 20:30:00',
        details: "从'张硕'变更为'李四'"
      }
    ];

    res.json({
      code: 0,
      data: mockLogs
    });
  } catch (error) {
    console.error('Audit logs error:', error);
    res.status(500).json({
      code: 1,
      message: '获取审批记录失败',
      error: error.message
    });
  }
});

module.exports = router;
