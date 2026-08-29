#!/bin/sh
set -e

cat > /usr/share/nginx/html/config.js <<EOF
window.__BACKEND_URL__ = "${BACKEND_URL}";
EOF
