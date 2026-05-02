#!/bin/bash
set -e

SERVER="tim@192.168.0.12"
DEPLOY_DIR="/home/tim/blog"

echo "==> Syncing source to server..."
ssh $SERVER "mkdir -p $DEPLOY_DIR"
rsync -az --exclude node_modules --exclude dist --exclude .git \
  ./ $SERVER:$DEPLOY_DIR/

echo "==> Building and deploying on server..."
ssh $SERVER "
  cd $DEPLOY_DIR &&
  docker build -t blog . &&
  docker compose down --remove-orphans 2>/dev/null || true &&
  docker compose up -d &&
  docker compose ps
"

echo "==> Done! Blog running at http://192.168.0.12:8090"

echo "==> Fetching current Cloudflare Quick Tunnel URL..."
TUNNEL_URL=$(ssh $SERVER "
  cd $DEPLOY_DIR &&
  docker logs --tail 80 blog-tunnel 2>&1 \
    | sed -n 's/.*\\(https:\\/\\/[^ ]*\\.trycloudflare\\.com\\).*/\\1/p' \
    | tail -n 1
")

if [ -n "$TUNNEL_URL" ]; then
  echo "==> Quick Tunnel URL: $TUNNEL_URL"
  echo "==> Note: Quick Tunnel URLs can change after restart/redeploy."
  echo "==> Any previous trycloudflare URL may be invalid now."
else
  echo "==> Quick Tunnel URL not found yet."
  echo "==> If tunnel just started, run this script again or check: docker logs blog-tunnel"
fi
