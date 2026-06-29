#!/bin/bash

# Crisp对话数据导出系统 - 快速启动脚本

set -e

echo "=========================================="
echo "Crisp对话数据导出系统 - 快速启动"
echo "=========================================="
echo ""

# 检查Node.js
if ! command -v node &> /dev/null; then
    echo "❌ Node.js未安装，请先安装Node.js >= 16.x"
    exit 1
fi

echo "✅ Node.js版本: $(node -v)"

# 检查npm
if ! command -v npm &> /dev/null; then
    echo "❌ npm未安装"
    exit 1
fi

echo "✅ npm版本: $(npm -v)"

# 检查PostgreSQL
if ! command -v psql &> /dev/null; then
    echo "⚠️  PostgreSQL未安装，请先安装并启动PostgreSQL"
    echo "   macOS: brew install postgresql@15"
    echo "   Ubuntu: sudo apt install postgresql"
    exit 1
fi

echo "✅ PostgreSQL已安装"
echo ""

# 询问是否已配置数据库
read -p "是否已创建数据库 'crisp_export'? (y/n): " DB_READY

if [ "$DB_READY" != "y" ]; then
    echo ""
    echo "请先执行以下命令创建数据库："
    echo "  psql -U postgres"
    echo "  CREATE DATABASE crisp_export;"
    echo "  \\q"
    echo ""
    echo "然后运行："
    echo "  psql -U postgres -d crisp_export -f backend/database/schema.sql"
    exit 1
fi

# 后端设置
echo ""
echo "=========================================="
echo "1. 后端设置"
echo "=========================================="

cd backend

if [ ! -f ".env" ]; then
    echo "📝 创建 .env 文件..."
    cp .env.example .env
    echo "⚠️  请编辑 backend/.env 文件，填入以下信息："
    echo "   - CRISP_WEBSITE_ID"
    echo "   - CRISP_API_TOKEN"
    echo "   - DATABASE_URL"
    echo ""
    read -p "配置完成后按Enter继续..."
fi

if [ ! -d "node_modules" ]; then
    echo "📦 安装后端依赖..."
    npm install
else
    echo "✅ 后端依赖已安装"
fi

# 前端设置
echo ""
echo "=========================================="
echo "2. 前端设置"
echo "=========================================="

cd ../frontend

if [ ! -d "node_modules" ]; then
    echo "📦 安装前端依赖..."
    npm install
else
    echo "✅ 前端依赖已安装"
fi

# 启动服务
echo ""
echo "=========================================="
echo "3. 启动服务"
echo "=========================================="

# 检查端口占用
if lsof -Pi :3001 -sTCP:LISTEN -t >/dev/null ; then
    echo "⚠️  端口 3001 已被占用"
    read -p "是否继续? (y/n): " CONTINUE
    if [ "$CONTINUE" != "y" ]; then
        exit 1
    fi
fi

if lsof -Pi :5173 -sTCP:LISTEN -t >/dev/null ; then
    echo "⚠️  端口 5173 已被占用"
    read -p "是否继续? (y/n): " CONTINUE
    if [ "$CONTINUE" != "y" ]; then
        exit 1
    fi
fi

echo ""
echo "🚀 正在启动服务..."
echo ""

# 启动后端（后台）
cd ../backend
echo "启动后端服务 (端口 3001)..."
npm run dev > ../logs/backend.log 2>&1 &
BACKEND_PID=$!
echo "后端 PID: $BACKEND_PID"

# 等待后端启动
sleep 3

# 检查后端是否成功启动
if ! kill -0 $BACKEND_PID 2>/dev/null; then
    echo "❌ 后端启动失败，查看日志: logs/backend.log"
    exit 1
fi

# 测试后端健康检查
if curl -s http://localhost:3001/health > /dev/null; then
    echo "✅ 后端服务启动成功"
else
    echo "⚠️  后端健康检查失败"
fi

# 启动前端（后台）
cd ../frontend
echo "启动前端服务 (端口 5173)..."
npm run dev > ../logs/frontend.log 2>&1 &
FRONTEND_PID=$!
echo "前端 PID: $FRONTEND_PID"

# 等待前端启动
sleep 3

echo ""
echo "=========================================="
echo "✅ 服务启动完成！"
echo "=========================================="
echo ""
echo "📊 访问地址:"
echo "   前端界面: http://localhost:5173"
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
echo "🛑 停止服务:"
echo "   kill $BACKEND_PID $FRONTEND_PID"
echo "   或按 Ctrl+C 然后运行: ./stop.sh"
echo ""
echo "=========================================="

# 保存PID到文件
mkdir -p ../logs
echo $BACKEND_PID > ../logs/backend.pid
echo $FRONTEND_PID > ../logs/frontend.pid

# 询问是否打开浏览器
read -p "是否打开浏览器? (y/n): " OPEN_BROWSER

if [ "$OPEN_BROWSER" = "y" ]; then
    if command -v open &> /dev/null; then
        open http://localhost:5173
    elif command -v xdg-open &> /dev/null; then
        xdg-open http://localhost:5173
    else
        echo "请手动打开: http://localhost:5173"
    fi
fi

echo ""
echo "✅ 系统运行中... 按 Ctrl+C 退出"
echo ""

# 等待用户中断
trap "echo ''; echo '正在停止服务...'; kill $BACKEND_PID $FRONTEND_PID 2>/dev/null; echo '服务已停止'; exit 0" INT

# 保持脚本运行
wait
