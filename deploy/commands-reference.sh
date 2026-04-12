#!/bin/bash
# 博客系统 10013端口 - 常用命令参考
# 复制需要的命令直接执行

PORT="10013"
CONTAINER_NAME="blog-${PORT}"
IMAGE_NAME="blog-image-${PORT}"

# ==========================================
# 容器管理命令
# ==========================================

# 查看容器状态
docker ps | grep ${CONTAINER_NAME}

# 查看所有容器（包括停止的）
docker ps -a | grep ${CONTAINER_NAME}

# 停止容器
docker stop ${CONTAINER_NAME}

# 启动容器
docker start ${CONTAINER_NAME}

# 重启容器
docker restart ${CONTAINER_NAME}

# 删除容器
docker rm -f ${CONTAINER_NAME}

# 查看容器日志
docker logs ${CONTAINER_NAME}

# 查看容器日志（实时）
docker logs -f ${CONTAINER_NAME}

# 查看容器日志（最近100行）
docker logs --tail 100 ${CONTAINER_NAME}

# ==========================================
# 镜像管理命令
# ==========================================

# 查看镜像
docker images | grep ${IMAGE_NAME}

# 删除镜像
docker rmi ${IMAGE_NAME}

# 重新构建并启动
cd /opt/blog-${PORT}/source && docker build -t ${IMAGE_NAME} -f Dockerfile . && docker restart ${CONTAINER_NAME}

# ==========================================
# 资源监控命令
# ==========================================

# 查看容器资源使用
docker stats ${CONTAINER_NAME} --no-stream

# 实时监控资源
docker stats ${CONTAINER_NAME}

# 执行监控脚本
/opt/blog-${PORT}/monitor.sh

# 查看监控日志
tail -f /opt/blog-${PORT}/logs/monitor.log

# ==========================================
# 日志管理命令
# ==========================================

# 查看Nginx访问日志
tail -f /opt/blog-${PORT}/logs/access.log

# 查看Nginx错误日志
tail -f /opt/blog-${PORT}/logs/error.log

# 手动执行日志轮转
logrotate -f /etc/logrotate.d/blog-${PORT}

# 清理旧日志
find /opt/blog-${PORT}/logs -name "*.log.*" -mtime +7 -delete

# ==========================================
# 数据管理命令
# ==========================================

# 查看数据目录
ls -la /opt/blog-${PORT}/data/

# 备份数据
tar -czf /opt/blog-${PORT}/backup-$(date +%Y%m%d).tar.gz -C /opt/blog-${PORT} data/

# 进入容器
docker exec -it ${CONTAINER_NAME} sh

# 查看容器内进程
docker exec ${CONTAINER_NAME} ps aux

# ==========================================
# 网络/端口检查
# ==========================================

# 检查端口占用
netstat -tlnp | grep ${PORT}

# 测试服务
curl -s http://localhost:${PORT} | head -20

# 测试API
curl -s http://localhost:${PORT}/api/articles | head -20

# ==========================================
# 故障排查命令
# ==========================================

# 查看容器详细信息
docker inspect ${CONTAINER_NAME}

# 查看容器退出码
docker inspect ${CONTAINER_NAME} --format='{{.State.ExitCode}}'

# 查看容器启动错误
docker logs ${CONTAINER_NAME} 2>&1 | grep -i error

# 清理所有未使用资源
docker system prune -f
