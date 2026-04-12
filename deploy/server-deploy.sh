#!/bin/bash
# 服务器端部署脚本 - 10013端口
# 使用方法: ./server-deploy.sh

PORT="10013"
CONTAINER_NAME="blog-${PORT}"
IMAGE_NAME="blog-image-${PORT}"
DATA_DIR="/opt/blog-${PORT}/data"
LOG_DIR="/opt/blog-${PORT}/logs"
DEPLOY_PACKAGE="/tmp/deploy-${PORT}.tar.gz"

echo "=========================================="
echo "博客系统部署 - 端口 ${PORT}"
echo "=========================================="

# 1. 清理旧进程和容器
echo "[1/7] 清理旧进程和容器..."
docker stop ${CONTAINER_NAME} 2>/dev/null
docker rm ${CONTAINER_NAME} 2>/dev/null
docker rmi ${IMAGE_NAME} 2>/dev/null

# 清理占用10013端口的进程
PID=$(lsof -ti:${PORT} 2>/dev/null)
if [ -n "$PID" ]; then
    echo "  终止占用端口 ${PORT} 的进程: $PID"
    kill -9 $PID 2>/dev/null
fi

# 清理其他可能占用端口的docker容器
OLD_CONTAINER=$(docker ps -a --filter "publish=${PORT}" --format "{{.Names}}" 2>/dev/null)
if [ -n "$OLD_CONTAINER" ]; then
    echo "  停止旧容器: $OLD_CONTAINER"
    docker stop $OLD_CONTAINER 2>/dev/null
    docker rm $OLD_CONTAINER 2>/dev/null
fi

# 2. 创建目录结构
echo "[2/7] 创建目录结构..."
mkdir -p ${DATA_DIR}
mkdir -p ${LOG_DIR}

# 3. 解压部署包
echo "[3/7] 解压部署包..."
if [ -f "${DEPLOY_PACKAGE}" ]; then
    cd /opt/blog-${PORT}
    tar -xzf ${DEPLOY_PACKAGE}
    mv deploy-${PORT}-* source 2>/dev/null || true
    echo "  部署包已解压到 /opt/blog-${PORT}/source"
else
    echo "  警告: 未找到部署包 ${DEPLOY_PACKAGE}"
    echo "  请确保已上传部署包"
    exit 1
fi

# 4. 构建Docker镜像
echo "[4/7] 构建Docker镜像..."
cd /opt/blog-${PORT}/source
docker build -t ${IMAGE_NAME} -f Dockerfile .

# 5. 启动容器
echo "[5/7] 启动容器..."
docker run -d \
    --name ${CONTAINER_NAME} \
    --restart unless-stopped \
    -p ${PORT}:${PORT} \
    -v ${DATA_DIR}:/app/data \
    -v ${LOG_DIR}:/var/log/nginx \
    --memory=512m \
    --cpus=1 \
    ${IMAGE_NAME}

# 6. 配置日志轮转
echo "[6/7] 配置日志轮转..."
cat > /etc/logrotate.d/blog-${PORT} << EOF
${LOG_DIR}/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 644 root root
    postrotate
        docker kill --signal HUP ${CONTAINER_NAME} 2>/dev/null || true
    endscript
}
EOF

echo "  日志轮转配置完成"
echo "  日志路径: ${LOG_DIR}"
echo "  保留7天，自动压缩"

# 7. 资源监控脚本
echo "[7/7] 创建资源监控脚本..."
cat > /opt/blog-${PORT}/monitor.sh << 'EOF'
#!/bin/bash
PORT="10013"
CONTAINER_NAME="blog-${PORT}"
MEMORY_LIMIT=4096  # 总内存限制MB
MEMORY_THRESHOLD=80  # 内存使用率阈值%

# 获取容器内存使用
CONTAINER_MEMORY=$(docker stats ${CONTAINER_NAME} --no-stream --format "{{.MemUsage}}" 2>/dev/null)
if [ -n "$CONTAINER_MEMORY" ]; then
    echo "=== 容器资源监控 [$(date)] ==="
    echo "容器: ${CONTAINER_NAME}"
    echo "内存使用: ${CONTAINER_MEMORY}"
    
    # 提取内存使用数值 (MB)
    MEM_USED=$(echo $CONTAINER_MEMORY | grep -oP '\d+\.?\d*(?=MiB)' | head -1)
    if [ -n "$MEM_USED" ]; then
        MEM_PERCENT=$(echo "scale=2; $MEM_USED / $MEMORY_LIMIT * 100" | bc 2>/dev/null || echo "0")
        echo "内存使用率: ${MEM_PERCENT}%"
        
        # 检查是否超过阈值
        if (( $(echo "$MEM_PERCENT > $MEMORY_THRESHOLD" | bc -l 2>/dev/null || echo "0") )); then
            echo "警告: 内存使用率超过 ${MEMORY_THRESHOLD}%!"
            echo "建议: 考虑重启容器或扩容"
        fi
    fi
    
    # CPU使用
    CPU_USAGE=$(docker stats ${CONTAINER_NAME} --no-stream --format "{{.CPUPerc}}" 2>/dev/null)
    echo "CPU使用: ${CPU_USAGE}"
    
    # 容器状态
    STATUS=$(docker inspect ${CONTAINER_NAME} --format='{{.State.Status}}' 2>/dev/null)
    echo "容器状态: ${STATUS}"
    
    if [ "$STATUS" != "running" ]; then
        echo "错误: 容器未运行!"
    fi
    echo "==========================="
else
    echo "错误: 无法获取容器状态，容器可能未运行"
fi
EOF
chmod +x /opt/blog-${PORT}/monitor.sh

# 添加到定时任务
crontab -l 2>/dev/null | grep -v "blog-${PORT}/monitor.sh" > /tmp/crontab.tmp 2>/dev/null || true
echo "*/5 * * * * /opt/blog-${PORT}/monitor.sh >> /opt/blog-${PORT}/logs/monitor.log 2>&1" >> /tmp/crontab.tmp
crontab /tmp/crontab.tmp
rm -f /tmp/crontab.tmp

echo "  监控脚本已创建"
echo "  每5分钟自动检查资源使用"

# 部署完成信息
echo ""
echo "=========================================="
echo "部署完成!"
echo "=========================================="
echo "访问地址: http://${PORT}:${PORT}"
echo "容器名称: ${CONTAINER_NAME}"
echo "镜像名称: ${IMAGE_NAME}"
echo "数据目录: ${DATA_DIR}"
echo "日志目录: ${LOG_DIR}"
echo ""
echo "常用命令:"
echo "  查看日志: docker logs -f ${CONTAINER_NAME}"
echo "  停止服务: docker stop ${CONTAINER_NAME}"
echo "  启动服务: docker start ${CONTAINER_NAME}"
echo "  重启服务: docker restart ${CONTAINER_NAME}"
echo "  查看状态: docker ps | grep ${CONTAINER_NAME}"
echo "  资源监控: /opt/blog-${PORT}/monitor.sh"
echo "=========================================="

# 等待容器启动
echo "等待容器启动..."
sleep 5

# 检查容器状态
if docker ps | grep -q ${CONTAINER_NAME}; then
    echo "容器运行正常!"
    docker ps | grep ${CONTAINER_NAME}
else
    echo "容器启动失败，查看日志:"
    docker logs ${CONTAINER_NAME} 2>&1 | tail -20
fi
