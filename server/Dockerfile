FROM node:22-alpine AS base

WORKDIR /app

# Bağımlılıkları kopyala ve kur
COPY package*.json ./
RUN npm ci --omit=dev

# Uygulama kaynak kodunu kopyala
COPY . .

# Yükleme klasörünü oluştur
RUN mkdir -p uploads

# Güvenlik: root olmayan kullanıcı
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
RUN chown -R appuser:appgroup /app
USER appuser

EXPOSE 3000

CMD ["node", "src/index.js"]
