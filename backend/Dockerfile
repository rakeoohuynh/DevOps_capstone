# ---------- Backend: ExpressJS ----------
# Dùng bản slim (glibc) để bcrypt tải được binary dựng sẵn, không cần build tools
FROM node:18-slim

ENV NODE_ENV=production
WORKDIR /app

# Cài dependencies trước để tận dụng cache layer
COPY package*.json ./
RUN npm install --omit=dev && npm cache clean --force

# Copy source
COPY --chown=node:node . .

# Chạy bằng user không phải root
USER node

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD node -e "require('http').get('http://localhost:'+(process.env.PORT||8000)+'/api/health',r=>process.exit(r.statusCode===200?0:1)).on('error',()=>process.exit(1))"

CMD ["node", "server.js"]
