FROM node:22-slim
WORKDIR /app

# Instala dependencias primero (mejor cache de capas)
COPY package*.json ./
RUN npm install --omit=dev

# Codigo
COPY src ./src

# El comando real (api o worker) lo define el Deployment de Kubernetes.
# Por defecto arranca la API.
EXPOSE 8080
CMD ["npm", "run", "api"]
