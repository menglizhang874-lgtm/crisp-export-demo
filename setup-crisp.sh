#!/bin/bash

# Crisp会话管理系统 - 一键部署脚本

set -e

echo "=========================================="
echo "🚀 Crisp会话管理系统 - 部署向导"
echo "=========================================="
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 检查命令是否存在
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# 打印成功消息
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

# 打印错误消息
print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# 打印警告消息
print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# 打印信息消息
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

echo "=========================================="
echo "步骤 1/6: 环境检查"
echo "=========================================="
echo ""

# 检查Node.js
if command_exists node; then
    NODE_VERSION=$(node -v)
    print_success "Node.js: $NODE_VERSION"
else
    print_error "Node.js 未安装！"
    echo "请安装Node.js >= 16.x"
    echo "macOS: brew install node@18"
    echo "Ubuntu: curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash - && sudo apt-get install -y nodejs"
    exit 1
fi

# 检查npm
if command_exists npm; then
    NPM_VERSION=$(npm -v)
    print_success "npm: $NPM_VERSION"
else
    print_error "npm 未安装！"
    exit 1
fi

# 检查PostgreSQL
if command_exists psql; then
    PSQL_VERSION=$(psql --version | awk '{print $3}')
    print_success "PostgreSQL: $PSQL_VERSION"

    # 检查PostgreSQL是否运行
    if pg_isready >/dev/null 2>&1; then
        print_success "PostgreSQL 服务运行中"
    else
        print_warning "PostgreSQL 未运行"
        read -p "是否启动PostgreSQL? (y/n): " START_PG
        if [ "$START_PG" = "y" ]; then
            if [[ "$OSTYPE" == "darwin"* ]]; then
                brew services start postgresql@15
            else
                sudo systemctl start postgresql
            fi
            print_success "PostgreSQL 已启动"
        else
            print_error "PostgreSQL 未运行，部署将失败"
            exit 1
        fi
    fi
else
    print_error "PostgreSQL 未安装！"
    echo "请安装PostgreSQL >= 13.x"
    echo "macOS: brew install postgresql@15"
    echo "Ubuntu: sudo apt install postgresql postgresql-contrib"
    exit 1
fi

echo ""
echo "=========================================="
echo "步骤 2/6: 配置Crisp API凭证"
echo "=========================================="
echo ""

print_info "请准备好以下信息："
echo "1. Crisp Website ID (从 https://app.crisp.chat/ 获取)"
echo "2. Crisp API Token (从 Settings → API 生成)"
echo ""

read -p "Crisp Website ID: " CRISP_WEBSITE_ID
read -p "Crisp API Token: " CRISP_API_TOKEN

if [ -z "$CRISP_WEBSITE_ID" ] || [ -z "$CRISP_API_TOKEN" ]; then
    print_error "Crisp凭证不能为空！"
    exit 1
fi

# 测试Crisp API连接
print_info "测试Crisp API连接..."
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
    -H "Authorization: Bearer $CRISP_API_TOKEN" \
    -H "X-Crisp-Tier: plugin" \
    "https://api.crisp.chat/v1/website/$CRISP_WEBSITE_ID/conversations/1")

if [ "$HTTP_CODE" = "200" ]; then
    print_success "Crisp API连接成功！"
else
    print_error "Crisp API连接失败 (HTTP $HTTP_CODE)"
    echo "请检查 Website ID 和 API Token 是否正确"
    exit 1
fi

echo ""
echo "=========================================="
echo "步骤 3/6: 创建数据库"
echo "=========================================="
echo ""

DB_NAME="crisp_sessions"
DB_USER="crisp_user"

read -p "数据库名称 [crisp_sessions]: " INPUT_DB_NAME
DB_NAME=${INPUT_DB_NAME:-$DB_NAME}

read -p "数据库用户 [crisp_user]: " INPUT_DB_USER
DB_USER=${INPUT_DB_USER:-$DB_USER}

read -sp "数据库密码: " DB_PASSWORD
echo ""

if [ -z "$DB_PASSWORD" ]; then
    print_error "数据库密码不能为空！"
    exit 1
fi

print_info "创建数据库和用户..."

# 创建数据库和用户
psql -U postgres <<EOF
-- 如果数据库已存在，先删除（谨慎操作！）
-- DROP DATABASE IF EXISTS $DB_NAME;
-- DROP USER IF EXISTS $DB_USER;

-- 创建数据库
CREATE DATABASE $DB_NAME;

-- 创建用户
CREATE USER $DB_USER WITH PASSWORD '$DB_PASSWORD';

-- 授予权限
GRANT ALL PRIVILEGES ON DATABASE $DB_NAME TO $DB_USER;
EOF

if [ $? -eq 0 ]; then
    print_success "数据库创建成功"
else
    print_error "数据库创建失败"
    exit 1
fi

# 执行表结构
print_info "创建数据库表..."
psql -U postgres -d $DB_NAME -f backend/database/schema.sql

if [ $? -eq 0 ]; then
    print_success "数据库表创建成功"
else
    print_error "数据库表创建失败"
    exit 1
fi

echo ""
echo "=========================================="
echo "步骤 4/6: 配置后端服务"
echo "=========================================="
echo ""

cd backend

# 安装依赖
print_info "安装后端依赖..."
npm install

if [ $? -eq 0 ]; then
    print_success "后端依赖安装成功"
else
    print_error "后端依赖安装失败"
    exit 1
fi

# 创建.env文件
print_info "创建配置文件..."
cat > .env <<EOF
# 服务器配置
PORT=3001
NODE_ENV=production

# Crisp API配置
CRISP_WEBSITE_ID=$CRISP_WEBSITE_ID
CRISP_API_TOKEN=$CRISP_API_TOKEN

# 数据库配置
DATABASE_URL=postgresql://$DB_USER:$DB_PASSWORD@localhost:5432/$DB_NAME

# 定时同步配置
SYNC_CRON_SCHEDULE=0 */30 * * * *
SYNC_ENABLED=true
EOF

print_success "配置文件创建成功"

# 创建数据库连接模块
print_info "创建数据库连接..."
mkdir -p database
cat > database/db.js <<'EOF'
const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL
});

pool.query('SELECT NOW()', (err, res) => {
  if (err) {
    console.error('❌ 数据库连接失败:', err);
  } else {
    console.log('✅ 数据库连接成功:', res.rows[0].now);
  }
});

module.exports = pool;
EOF

print_success "数据库连接模块创建成功"

echo ""
echo "=========================================="
echo "步骤 5/6: 测试后端服务"
echo "=========================================="
echo ""

# 启动后端（后台）
print_info "启动后端服务..."
npm start > ../logs/backend.log 2>&1 &
BACKEND_PID=$!
echo $BACKEND_PID > ../logs/backend.pid

print_success "后端服务已启动 (PID: $BACKEND_PID)"

# 等待服务启动
sleep 3

# 测试健康检查
print_info "测试后端健康检查..."
HEALTH_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3001/health)

if [ "$HEALTH_CODE" = "200" ]; then
    print_success "后端服务运行正常！"
else
    print_error "后端健康检查失败 (HTTP $HEALTH_CODE)"
    echo "请查看日志: logs/backend.log"
    exit 1
fi

# 测试Crisp同步
print_info "测试Crisp数据同步..."
echo ""
read -p "是否测试同步最近3天的数据? (y/n): " TEST_SYNC

if [ "$TEST_SYNC" = "y" ]; then
    START_DATE=$(date -v-3d +%Y-%m-%d 2>/dev/null || date -d '3 days ago' +%Y-%m-%d)
    END_DATE=$(date +%Y-%m-%d)

    echo "同步时间范围: $START_DATE ~ $END_DATE"

    curl -X POST "http://localhost:3001/api/crisp/sync" \
        -H "Content-Type: application/json" \
        -d "{\"start_date\": \"$START_DATE\", \"end_date\": \"$END_DATE\", \"page_size\": 50}" \
        -s | python3 -m json.tool || echo "同步请求已发送，请稍后查看日志"

    echo ""
    print_success "同步测试完成"
fi

cd ..

echo ""
echo "=========================================="
echo "步骤 6/6: 配置前端服务"
echo "=========================================="
echo ""

cd frontend

# 安装依赖
print_info "安装前端依赖..."
npm install

if [ $? -eq 0 ]; then
    print_success "前端依赖安装成功"
else
    print_error "前端依赖安装失败"
    exit 1
fi

# 创建.env文件
cat > .env <<EOF
VITE_API_BASE_URL=http://localhost:3001
EOF

print_success "前端配置完成"

# 启动前端（后台）
print_info "启动前端服务..."
npm run dev > ../logs/frontend.log 2>&1 &
FRONTEND_PID=$!
echo $FRONTEND_PID > ../logs/frontend.pid

print_success "前端服务已启动 (PID: $FRONTEND_PID)"

# 等待前端启动
sleep 3

cd ..

echo ""
echo "=========================================="
echo "✅ 部署完成！"
echo "=========================================="
echo ""

print_success "系统已成功部署！"
echo ""
echo "📊 服务信息:"
echo "   前端地址: http://localhost:5173"
echo "   后端API:  http://localhost:3001"
echo ""
echo "📝 进程信息:"
echo "   后端 PID: $BACKEND_PID"
echo "   前端 PID: $FRONTEND_PID"
echo ""
echo "📋 日志文件:"
echo "   后端: logs/backend.log"
echo "   前端: logs/frontend.log"
echo ""
echo "🗄️  数据库:"
echo "   名称: $DB_NAME"
echo "   用户: $DB_USER"
echo "   连接: psql -U $DB_USER -d $DB_NAME"
echo ""
echo "🛑 停止服务:"
echo "   ./stop.sh"
echo "   或: kill $BACKEND_PID $FRONTEND_PID"
echo ""
echo "=========================================="

# 询问是否打开浏览器
read -p "是否打开浏览器? (y/n): " OPEN_BROWSER

if [ "$OPEN_BROWSER" = "y" ]; then
    if command_exists open; then
        open http://localhost:5173
    elif command_exists xdg-open; then
        xdg-open http://localhost:5173
    else
        print_info "请手动打开: http://localhost:5173"
    fi
fi

echo ""
print_success "部署成功！系统正在运行..."
echo ""
echo "📖 查看完整部署文档: CRISP_DEPLOYMENT_GUIDE.md"
echo ""
