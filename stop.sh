#!/bin/bash

# Crisp对话数据导出系统 - 停止脚本

echo "正在停止Crisp对话数据导出系统..."

# 从PID文件读取进程ID
BACKEND_PID_FILE="logs/backend.pid"
FRONTEND_PID_FILE="logs/frontend.pid"

if [ -f "$BACKEND_PID_FILE" ]; then
    BACKEND_PID=$(cat $BACKEND_PID_FILE)
    if kill -0 $BACKEND_PID 2>/dev/null; then
        echo "停止后端服务 (PID: $BACKEND_PID)..."
        kill $BACKEND_PID
    else
        echo "后端服务已停止"
    fi
    rm $BACKEND_PID_FILE
else
    echo "未找到后端PID文件"
fi

if [ -f "$FRONTEND_PID_FILE" ]; then
    FRONTEND_PID=$(cat $FRONTEND_PID_FILE)
    if kill -0 $FRONTEND_PID 2>/dev/null; then
        echo "停止前端服务 (PID: $FRONTEND_PID)..."
        kill $FRONTEND_PID
    else
        echo "前端服务已停止"
    fi
    rm $FRONTEND_PID_FILE
else
    echo "未找到前端PID文件"
fi

# 额外清理：杀死所有相关进程
pkill -f "node.*server.js" 2>/dev/null
pkill -f "vite" 2>/dev/null

echo "✅ 所有服务已停止"
