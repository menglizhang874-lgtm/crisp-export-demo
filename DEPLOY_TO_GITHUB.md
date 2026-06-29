# 📦 部署到GitHub Pages指南

## 🎯 目标

将Crisp会话管理系统的Demo部署到GitHub Pages，让任何人都可以通过链接访问。

---

## 📋 前置准备

### 1. GitHub账号
确保你已经有GitHub账号：https://github.com

### 2. Git已安装
检查Git是否已安装：
```bash
git --version
```

如果没有安装，请先安装Git：
- macOS: `brew install git`
- Windows: 下载 https://git-scm.com/
- Linux: `sudo apt install git`

---

## 🚀 部署步骤

### 步骤1: 在GitHub上创建仓库

1. 登录 https://github.com
2. 点击右上角的 **"+"** → **"New repository"**
3. 填写仓库信息：
   - **Repository name**: `crisp-export-demo`
   - **Description**: `Crisp会话管理系统 - 整合4个API端点的客服数据管理界面`
   - **Public** (选择公开，GitHub Pages需要)
   - ✅ 勾选 **"Add a README file"** (或者不勾选，因为我们本地已有)
4. 点击 **"Create repository"**

### 步骤2: 本地Git初始化（如果还没有）

```bash
cd /Users/tal/crisp-export-demo

# 初始化Git仓库（如果还没有初始化）
git init

# 添加所有文件
git add .

# 创建第一次提交
git commit -m "Initial commit: Crisp会话管理系统Demo"
```

### 步骤3: 连接到GitHub远程仓库

```bash
# 添加远程仓库（替换 YOUR_USERNAME 为你的GitHub用户名）
git remote add origin https://github.com/YOUR_USERNAME/crisp-export-demo.git

# 检查远程仓库是否添加成功
git remote -v
```

### 步骤4: 推送代码到GitHub

```bash
# 推送到main分支
git branch -M main
git push -u origin main
```

**如果遇到认证问题**：
- 使用Personal Access Token (推荐)
- 或配置SSH密钥

### 步骤5: 启用GitHub Pages

1. 在GitHub仓库页面，点击 **"Settings"**
2. 在左侧菜单找到 **"Pages"**
3. 在 **"Source"** 下拉菜单选择：
   - **Branch**: `main`
   - **Folder**: `/ (root)`
4. 点击 **"Save"**
5. 等待1-2分钟，页面会显示：
   ```
   ✅ Your site is live at https://YOUR_USERNAME.github.io/crisp-export-demo/
   ```

### 步骤6: 访问你的Demo

打开浏览器访问：

- **首页**: `https://YOUR_USERNAME.github.io/crisp-export-demo/`
- **Crisp会话管理**: `https://YOUR_USERNAME.github.io/crisp-export-demo/crisp-session-demo.html`
- **工单管理**: `https://YOUR_USERNAME.github.io/crisp-export-demo/demo.html`

---

## 🔄 更新Demo

当你修改了demo文件后，重新部署只需：

```bash
# 添加修改的文件
git add .

# 提交修改
git commit -m "Update: 更新日期选择器功能"

# 推送到GitHub
git push origin main
```

GitHub Pages会自动更新（通常1-2分钟内生效）。

---

## 📝 自定义域名（可选）

如果你有自己的域名，可以：

1. 在仓库根目录创建 `CNAME` 文件：
   ```
   demo.yourdomain.com
   ```

2. 在你的域名DNS设置中添加CNAME记录：
   ```
   demo  →  YOUR_USERNAME.github.io
   ```

3. 在GitHub Pages设置中填入你的域名

---

## ⚠️ 注意事项

### 1. 不要提交敏感信息

`.gitignore` 已经配置好，以下文件不会被提交：
- `.env` - 环境变量（包含API密钥）
- `node_modules/` - 依赖包
- `logs/` - 日志文件

**确认敏感文件已被忽略**：
```bash
git status
# 确保 .env 等文件不在列表中
```

### 2. Demo数据是模拟的

- HTML demo文件使用的是**模拟数据**
- 不会连接到真实的Crisp API
- 安全公开，可以分享给任何人

### 3. 完整系统部署

如果要部署**完整的后端系统**（包含数据库、API服务）：
- 参考 [CRISP_DEPLOYMENT_GUIDE.md](CRISP_DEPLOYMENT_GUIDE.md)
- 需要部署到服务器（不是GitHub Pages）
- GitHub Pages只能托管静态HTML文件

---

## 🎉 完成！

现在你可以：

1. ✅ 把链接分享给同事查看Demo
2. ✅ 在README.md中更新在线Demo链接
3. ✅ 在会议中直接打开链接演示
4. ✅ 发送给客户预览功能

**分享链接**:
```
🚀 Crisp会话管理系统Demo
https://YOUR_USERNAME.github.io/crisp-export-demo/

查看完整功能演示，包括：
✓ 数据整合展示
✓ 日历选择器
✓ 周期导出功能
✓ 批量操作
```

---

## 🆘 遇到问题？

### 问题1: git push被拒绝

**错误**: `! [rejected] main -> main (fetch first)`

**解决**:
```bash
git pull origin main --rebase
git push origin main
```

### 问题2: GitHub Pages没有显示

**检查**:
1. 确认仓库是Public
2. 确认GitHub Pages已启用（Settings → Pages）
3. 确认Branch选择的是`main`，Folder是`/ (root)`
4. 等待2-5分钟让GitHub构建

### 问题3: 页面404错误

**检查**:
1. 确认文件名正确（区分大小写）
2. 确认文件已提交到Git：`git ls-files`
3. 访问正确的URL（包含文件名）

### 问题4: 需要认证

**使用Personal Access Token**:
1. GitHub头像 → Settings → Developer settings → Personal access tokens
2. Generate new token (classic)
3. 勾选 `repo` 权限
4. 复制token（只显示一次！）
5. 推送时使用token作为密码

---

**需要更多帮助？**
- 查看 [GitHub Pages官方文档](https://docs.github.com/pages)
- 提交Issue到本仓库
