#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# DNS Lab - Shutdown Script
# ─────────────────────────────────────────────────────────────────────────────

set -e

echo "🛑 Stopping DNS Lab..."
docker compose down -v
echo "✅ DNS Lab stopped and volumes removed."
