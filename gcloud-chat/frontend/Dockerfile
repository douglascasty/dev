FROM nginx:1.27-alpine

COPY public /usr/share/nginx/html
COPY default.conf.template /etc/nginx/templates/default.conf.template
COPY docker-entrypoint.sh /docker-entrypoint.d/40-inject-backend-url.sh
RUN chmod +x /docker-entrypoint.d/40-inject-backend-url.sh

ENV BACKEND_URL=http://localhost:8080
ENV PORT=8080
EXPOSE 8080
