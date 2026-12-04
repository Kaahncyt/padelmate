FROM node:20-alpine
WORKDIR /app

# Build context is the project root.
COPY gateway/package*.json ./
RUN npm install --omit=dev
COPY gateway/ ./

# Kubernetes tidak memiliki bind mount ./frontend seperti Docker Compose.
# Karena itu frontend disertakan langsung ke dalam image gateway.
COPY frontend/ /frontend/

EXPOSE 3000
CMD ["npm", "start"]
