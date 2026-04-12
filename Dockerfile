FROM maven:3.8-openjdk-8 AS backend-build
WORKDIR /app
COPY backend/pom.xml .
RUN mvn dependency:go-offline -B
COPY backend/src ./src
RUN mvn clean package -DskipTests

FROM node:18-alpine AS frontend-build
WORKDIR /app
COPY frontend/package*.json ./
RUN npm install
COPY frontend .
RUN npm run build

FROM openjdk:8-jdk-alpine
WORKDIR /app

RUN apk add --no-cache nginx logrotate

COPY --from=backend-build /app/target/*.jar /app/backend.jar
COPY --from=frontend-build /app/dist /usr/share/nginx/html
COPY nginx-standalone.conf /etc/nginx/conf.d/default.conf

RUN rm -f /etc/nginx/conf.d/default.conf.bak 2>/dev/null || true && \
    rm -f /etc/nginx/sites-enabled/default 2>/dev/null || true

RUN mkdir -p /app/data /var/log/blog_10012

COPY logrotate_10012.conf /etc/logrotate.d/blog_10012
COPY monitor_10012.sh /app/monitor_10012.sh
RUN chmod +x /app/monitor_10012.sh

RUN echo '#!/bin/sh' > /app/start.sh && \
    echo 'mkdir -p /var/log/blog_10012' >> /app/start.sh && \
    echo 'nginx' >> /app/start.sh && \
    echo 'nohup /app/monitor_10012.sh > /var/log/blog_10012/monitor.log 2>&1 &' >> /app/start.sh && \
    echo 'java -Xmx512m -jar /app/backend.jar --server.port=8080' >> /app/start.sh && \
    chmod +x /app/start.sh

EXPOSE 10012

ENV DATA_DIR=/app/data

CMD ["/app/start.sh"]
