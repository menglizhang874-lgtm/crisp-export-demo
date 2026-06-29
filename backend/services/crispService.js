const axios = require('axios');

class CrispService {
  constructor(websiteId, apiToken) {
    this.websiteId = websiteId;
    this.baseURL = 'https://api.crisp.chat/v1';
    this.client = axios.create({
      baseURL: this.baseURL,
      headers: {
        'Authorization': `Bearer ${apiToken}`,
        'X-Crisp-Tier': 'plugin'
      }
    });
  }

  /**
   * 获取对话列表
   * @param {number} pageNumber - 页码
   * @returns {Promise<Array>} 对话列表
   */
  async listConversations(pageNumber = 1) {
    try {
      const response = await this.client.get(
        `/website/${this.websiteId}/conversations/${pageNumber}`
      );
      return response.data.data || [];
    } catch (error) {
      console.error('Failed to list conversations:', error.message);
      throw error;
    }
  }

  /**
   * 获取对话消息
   * @param {string} sessionId - 会话ID
   * @returns {Promise<Array>} 消息列表
   */
  async getMessages(sessionId) {
    try {
      const response = await this.client.get(
        `/website/${this.websiteId}/conversation/${sessionId}/messages`
      );
      return response.data.data || [];
    } catch (error) {
      console.error(`Failed to get messages for ${sessionId}:`, error.message);
      throw error;
    }
  }

  /**
   * 获取对话详情
   * @param {string} sessionId - 会话ID
   * @returns {Promise<Object>} 对话详情
   */
  async getConversation(sessionId) {
    try {
      const response = await this.client.get(
        `/website/${this.websiteId}/conversation/${sessionId}`
      );
      return response.data.data || {};
    } catch (error) {
      console.error(`Failed to get conversation ${sessionId}:`, error.message);
      throw error;
    }
  }

  /**
   * 获取对话元数据
   * @param {string} sessionId - 会话ID
   * @returns {Promise<Object>} 元数据
   */
  async getConversationMetas(sessionId) {
    try {
      const response = await this.client.get(
        `/website/${this.websiteId}/conversation/${sessionId}/meta`
      );
      return response.data.data || {};
    } catch (error) {
      console.error(`Failed to get metas for ${sessionId}:`, error.message);
      throw error;
    }
  }

  /**
   * 整合单个对话的完整数据
   * @param {string} sessionId - 会话ID
   * @returns {Promise<Object>} 整合后的对话数据
   */
  async fetchCompleteConversationData(sessionId) {
    try {
      // 并行请求所有数据
      const [messages, conversation, metas] = await Promise.all([
        this.getMessages(sessionId),
        this.getConversation(sessionId),
        this.getConversationMetas(sessionId)
      ]);

      // 计算首次响应时间
      const firstResponseTime = this.calculateFirstResponseTime(messages);
      const messageCount = messages.length;
      const lastMessageAt = messages.length > 0
        ? new Date(messages[messages.length - 1].timestamp)
        : null;

      // 数据整合
      return {
        session_id: sessionId,
        website_id: this.websiteId,

        // 从 conversation 获取
        wechat_nickname: metas.wechat || conversation.people?.user?.nickname || '',
        student_uid: metas.student_uid || conversation.people?.user?.user_id || '',
        student_name: metas.student_name || conversation.people?.user?.nickname || '',
        platform: metas.platform || '',
        platform_order_id: metas.platform_order_id || '',

        creator_name: conversation.assigned?.nickname || '',
        person_in_charge: conversation.assigned?.nickname || '',

        created_at: new Date(conversation.created_at),
        updated_at: new Date(conversation.updated_at || conversation.created_at),
        last_message_at: lastMessageAt,

        result_status: conversation.status === 'resolved' ? '已结单' : '未结单',
        response_status: '未回访', // 默认值，需要业务逻辑判断

        message_count: messageCount,
        first_response_time: firstResponseTime,

        // 保存完整元数据
        raw_metadata: metas
      };
    } catch (error) {
      console.error(`Failed to fetch complete data for ${sessionId}:`, error.message);
      return null;
    }
  }

  /**
   * 计算首次响应时间（秒）
   * @param {Array} messages - 消息列表
   * @returns {number} 首次响应时长
   */
  calculateFirstResponseTime(messages) {
    if (messages.length < 2) return 0;

    const userMessage = messages.find(m => m.from === 'user');
    const operatorMessage = messages.find(m => m.from === 'operator');

    if (!userMessage || !operatorMessage) return 0;

    const userTime = new Date(userMessage.timestamp).getTime();
    const operatorTime = new Date(operatorMessage.timestamp).getTime();

    return Math.max(0, Math.floor((operatorTime - userTime) / 1000));
  }

  /**
   * 批量同步对话数据
   * @param {Object} options - 同步选项
   * @param {Date} options.startDate - 开始日期
   * @param {Date} options.endDate - 结束日期
   * @param {number} options.pageSize - 每页数量
   * @returns {Promise<Object>} 同步结果统计
   */
  async syncConversations({ startDate, endDate, pageSize = 50 }) {
    const results = {
      total_synced: 0,
      success_count: 0,
      failed_count: 0,
      failed_sessions: []
    };

    try {
      let pageNumber = 1;
      let hasMore = true;

      while (hasMore) {
        // 获取对话列表
        const conversations = await this.listConversations(pageNumber);

        if (conversations.length === 0) {
          hasMore = false;
          break;
        }

        // 筛选时间范围内的对话
        const filteredConversations = conversations.filter(conv => {
          const createdAt = new Date(conv.created_at);
          return createdAt >= startDate && createdAt <= endDate;
        });

        // 批量处理每个对话
        for (const conv of filteredConversations) {
          try {
            const completeData = await this.fetchCompleteConversationData(conv.session_id);

            if (completeData) {
              // 这里应该保存到数据库
              // await database.saveConversation(completeData);
              results.success_count++;
            } else {
              results.failed_count++;
              results.failed_sessions.push(conv.session_id);
            }

            results.total_synced++;
          } catch (error) {
            results.failed_count++;
            results.failed_sessions.push(conv.session_id);
            console.error(`Failed to process ${conv.session_id}:`, error.message);
          }
        }

        pageNumber++;

        // 避免请求过快
        await this.sleep(1000);
      }

      return results;
    } catch (error) {
      console.error('Sync failed:', error.message);
      throw error;
    }
  }

  /**
   * 延迟函数
   * @param {number} ms - 毫秒数
   */
  sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}

module.exports = CrispService;
