# 本地构建并上传部署包到服务器 - 10013端口
# 使用方法: .\local-build.ps1

$SERVER_IP = "49.235.161.106"
$SERVER_USER = "root"
$SSH_KEY = "$env:USERPROFILE\.ssh\id_rsa"
$REMOTE_DIR = "/opt/blog-10013"

Write-Host "=== 博客系统 10013 本地构建 ===" -ForegroundColor Green

# 检查SSH密钥
if (-not (Test-Path $SSH_KEY)) {
    Write-Error "SSH密钥不存在: $SSH_KEY"
    exit 1
}

# 创建临时部署目录
$DEPLOY_DIR = "deploy-10013-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force -Path $DEPLOY_DIR | Out-Null

Write-Host "复制项目文件..." -ForegroundColor Yellow
Copy-Item -Recurse backend $DEPLOY_DIR/
Copy-Item -Recurse frontend $DEPLOY_DIR/
Copy-Item Dockerfile.10013 $DEPLOY_DIR/Dockerfile

# 打包
Write-Host "打包部署文件..." -ForegroundColor Yellow
Compress-Archive -Path "$DEPLOY_DIR\*" -DestinationPath "deploy-10013.zip" -Force

# 上传到服务器
Write-Host "上传到服务器 $SERVER_IP..." -ForegroundColor Yellow
scp -i $SSH_KEY "deploy-10013.zip" "${SERVER_USER}@${SERVER_IP}:/tmp/"

# 清理本地临时文件
Remove-Item -Recurse -Force $DEPLOY_DIR
Remove-Item -Force "deploy-10013.zip"

Write-Host "上传完成！" -ForegroundColor Green
Write-Host "请在服务器上执行部署脚本" -ForegroundColor Cyan
