# Stage 1: Build Vite production bundle
FROM node:22-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .

# Optional build-time overrides; falls back to .env when unset
ARG VITE_API_BASE_URL
ARG VITE_BASE_URL

RUN [ -n "$VITE_API_BASE_URL" ] && export VITE_API_BASE_URL || unset VITE_API_BASE_URL; \
    [ -n "$VITE_BASE_URL" ] && export VITE_BASE_URL || unset VITE_BASE_URL; \
    npm run build

# Stage 2: Serve production static files with Nginx + reverse proxy template
FROM nginx:alpine

COPY nginx.conf /etc/nginx/templates/default.conf.template
COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1/health >/dev/null || exit 1

CMD ["nginx", "-g", "daemon off;"]
