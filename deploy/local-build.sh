#!/bin/bash
# 本地构建并上传部署包到服务器 - 10013端口 (Linux/Mac)
# 使用方法: ./local-build.sh

SERVER_IP="49.235.161.106"
SERVER_USER="root"
SSH_KEY="$HOME/.ssh/id_rsa"

echo "=== 博客系统 10013 本地构建 ==="

# 检查SSH密钥
if [ ! -f "$SSH_KEY" ]; then
    echo "错误: SSH密钥不存在: $SSH_KEY"
    exit 1
fi

# 创建临时部署目录
DEPLOY_DIR="deploy-10013-$(date +%Y%m%d-%H%M%S)"
mkdir -p $DEPLOY_DIR

echo "复制项目文件..."
cp -r backend $DEPLOY_DIR/
cp -r frontend $DEPLOY_DIR/
cp Dockerfile.10013 $DEPLOY_DIR/Dockerfile

# 打包
echo "打包部署文件..."
tar -czf deploy-10013.tar.gz $DEPLOY_DIR

# 上传到服务器
echo "上传到服务器 $SERVER_IP..."
scp -i $SSH_KEY deploy-10013.tar.gz ${SERVER_USER}@${SERVER_IP}:/tmp/

# 清理本地临时文件
rm -rf $DEPLOY_DIR
rm -f deploy-10013.tar.gz

echo "上传完成！"
echo "请在服务器上执行部署脚本"
