# Mastermind Game Docker Deployment

## 构建 Docker 镜像

```bash
cd webapp/frontend

# 构建镜像（标签为 mastermind:latest）
docker build -t mastermind:latest .

# 构建并指定版本号
docker build -t mastermind:1.0.0 .
```

## 运行 Docker 容器

```bash
# 基础运行（暴露 80 端口）
docker run -d -p 80:80 --name mastermind-game mastermind:latest

# 运行在特定端口（例如 8080）
docker run -d -p 8080:80 --name mastermind-game mastermind:latest

# 带环境变量运行
docker run -d -p 80:80 --name mastermind-game -e NODE_ENV=production mastermind:latest
```

## 访问应用

构建完成后，访问：
- 本地: http://localhost:80 (或 http://localhost:8080)
- 如果在远程服务器上: http://your-server-ip:80

## 常用命令

```bash
# 查看运行中的容器
docker ps

# 查看容器日志
docker logs mastermind-game

# 停止容器
docker stop mastermind-game

# 删除容器
docker rm mastermind-game

# 删除镜像
docker rmi mastermind:latest

# 进入容器 shell
docker exec -it mastermind-game sh

# 查看镜像大小
docker images mastermind:latest
```

## Docker Compose (可选)

创建 `docker-compose.yml`：

```yaml
version: '3.8'

services:
  mastermind:
    build:
      context: .
      dockerfile: Dockerfile
    ports:
      - "80:80"
    environment:
      - NODE_ENV=production
    restart: unless-stopped
```

运行：
```bash
docker-compose up -d
```

## 镜像信息

- **基础镜像**：node:18-alpine（构建）+ nginx:alpine（运行）
- **大小**：约 60-80 MB（优化后）
- **端口**：80（HTTP）
- **性能**：Gzip 压缩、缓存策略、SPA 路由配置

## 生产部署建议

1. 使用 HTTPS（配置 SSL 证书）
2. 添加安全头（HSTS, CSP）
3. 使用反向代理（Nginx）
4. 配置日志收集
5. 监控容器健康状态
6. 使用容器编排工具（Kubernetes）
