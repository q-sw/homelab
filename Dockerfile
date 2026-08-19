# Stage 1: Build documentation with MkDocs Material
FROM python:3.11-alpine AS builder

WORKDIR /app

RUN pip install --no-cache-dir \
    mkdocs \
    mkdocs-material \
    pymdown-extensions

COPY mkdocs.yml ./
COPY docs/ ./docs/

RUN mkdocs build -d site

# Stage 2: Serve compiled HTML site with Nginx
FROM nginx:alpine AS runner

COPY --from=builder /app/site /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
