#!/bin/bash

# 检查系统环境是否满足运行要求

echo "=========================================="
echo "Crisp对话数据导出系统 - 环境检查"
echo "=========================================="
echo ""

PASS_COUNT=0
FAIL_COUNT=0

# 检查函数
check_requirement() {
    local name=$1
    local command=$2
    local min_version=$3

    if command -v $command &> /dev/null; then
        local version=$($command --version 2>&1 | head -n 1)
        echo "✅ $name: $version"
        ((PASS_COUNT++))
        return 0
    else
        echo "❌ $name: 未安装"
        echo "   建议: $4"
        ((FAIL_COUNT++))
        return 1
    fi
}

# 检查Node.js
echo "1. 检查Node.js"
if command -v node &> /dev/null; then
    VERSION=$(node -v | sed 's/v//')
    MAJOR=$(echo $VERSION | cut -d. -f1)
    if [ "$MAJOR" -ge 16 ]; then
        echo "✅ Node.js: v$VERSION (要求 >= 16.x)"
        ((PASS_COUNT++))
    else
        echo "⚠️  Node.js: v$VERSION (要求 >= 16.x，建议升级)"
        ((FAIL_COUNT++))
    fi
else
    echo "❌ Node.js: 未安装"
    echo "   安装命令: https://nodejs.org/"
    ((FAIL_COUNT++))
fi
echo ""

# 检查npm
echo "2. 检查npm"
check_requirement "npm" "npm" "6.x" "随Node.js一起安装"
echo ""

# 检查PostgreSQL
echo "3. 检查PostgreSQL"
if command -v psql &> /dev/null; then
    VERSION=$(psql --version | awk '{print $3}')
    echo "✅ PostgreSQL: $VERSION"

    # 检查服务状态
    if pg_isready &> /dev/null; then
        echo "✅ PostgreSQL服务: 运行中"
        ((PASS_COUNT++))
    else
        echo "⚠️  PostgreSQL服务: 未运行"
        echo "   启动命令 (macOS): brew services start postgresql"
        echo "   启动命令 (Linux): sudo systemctl start postgresql"
    fi
    ((PASS_COUNT++))
else
    echo "❌ PostgreSQL: 未安装"
    echo "   安装命令 (macOS): brew install postgresql"
    echo "   安装命令 (Ubuntu): sudo apt install postgresql"
    ((FAIL_COUNT++))
fi
echo ""

# 检查Git (可选)
echo "4. 检查Git (可选)"
check_requirement "Git" "git" "2.x" "brew install git 或 apt install git"
echo ""

# 检查curl (用于测试API)
echo "5. 检查curl (可选)"
check_requirement "curl" "curl" "7.x" "通常系统自带"
echo ""

# 检查端口占用
echo "6. 检查端口占用"
if command -v lsof &> /dev/null; then
    if lsof -Pi :3001 -sTCP:LISTEN -t >/dev/null 2>&1; then
        echo "⚠️  端口 3001 (后端): 已被占用"
        lsof -i :3001 | grep LISTEN
    else
        echo "✅ 端口 3001 (后端): 可用"
        ((PASS_COUNT++))
    fi

    if lsof -Pi :5173 -sTCP:LISTEN -t >/dev/null 2>&1; then
        echo "⚠️  端口 5173 (前端): 已被占用"
        lsof -i :5173 | grep LISTEN
    else
        echo "✅ 端口 5173 (前端): 可用"
        ((PASS_COUNT++))
    fi
else
    echo "ℹ️  无法检查端口占用 (lsof未安装)"
fi
echo ""

# 检查项目配置
echo "7. 检查项目配置"
if [ -f "backend/.env" ]; then
    echo "✅ backend/.env: 存在"

    # 检查关键配置
    if grep -q "CRISP_WEBSITE_ID=your_website_id" backend/.env; then
        echo "⚠️  CRISP_WEBSITE_ID: 未配置 (仍为示例值)"
    else
        echo "✅ CRISP_WEBSITE_ID: 已配置"
        ((PASS_COUNT++))
    fi

    if grep -q "CRISP_API_TOKEN=your_api_token" backend/.env; then
        echo "⚠️  CRISP_API_TOKEN: 未配置 (仍为示例值)"
    else
        echo "✅ CRISP_API_TOKEN: 已配置"
        ((PASS_COUNT++))
    fi
else
    echo "❌ backend/.env: 不存在"
    echo "   运行: cp backend/.env.example backend/.env"
    ((FAIL_COUNT++))
fi
echo ""

# 检查数据库
echo "8. 检查数据库"
if command -v psql &> /dev/null && pg_isready &> /dev/null; then
    if psql -U postgres -lqt | cut -d \| -f 1 | grep -qw crisp_export; then
        echo "✅ 数据库 crisp_export: 存在"
        ((PASS_COUNT++))
    else
        echo "❌ 数据库 crisp_export: 不存在"
        echo "   创建命令: psql -U postgres -c 'CREATE DATABASE crisp_export;'"
        ((FAIL_COUNT++))
    fi
else
    echo "ℹ️  无法检查数据库 (PostgreSQL未运行)"
fi
echo ""

# 汇总
echo "=========================================="
echo "检查结果汇总"
echo "=========================================="
echo "✅ 通过: $PASS_COUNT 项"
echo "❌ 失败: $FAIL_COUNT 项"
echo ""

if [ $FAIL_COUNT -eq 0 ]; then
    echo "🎉 所有检查通过！可以运行 ./quick-start.sh 启动系统"
    exit 0
else
    echo "⚠️  存在 $FAIL_COUNT 项未通过，请先解决上述问题"
    echo ""
    echo "快速修复建议:"
    echo "1. 安装缺失的软件"
    echo "2. 配置 backend/.env 文件"
    echo "3. 创建PostgreSQL数据库"
    echo "4. 运行数据库脚本: psql -U postgres -d crisp_export -f backend/database/schema.sql"
    exit 1
fi
