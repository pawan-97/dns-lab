#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# DNS Lab - Startup Script
# ─────────────────────────────────────────────────────────────────────────────

set -e

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'
BOLD='\033[1m'

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════════════════════╗"
echo "║                                                                  ║"
echo "║              🌐 DNS Learning Lab - Starting Up                   ║"
echo "║                                                                  ║"
echo "╚══════════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Build and start all containers
echo -e "${YELLOW}📦 Building and starting containers...${NC}"
docker compose up -d --build

echo ""
echo -e "${YELLOW}⏳ Waiting for services to be ready...${NC}"
sleep 10

# Health checks
echo ""
echo -e "${BOLD}🔍 Running health checks...${NC}"

check_service() {
    local name=$1
    local cmd=$2
    if eval "$cmd" > /dev/null 2>&1; then
        echo -e "  ${GREEN}✅ $name${NC}"
    else
        echo -e "  ${RED}❌ $name${NC}"
    fi
}

check_service "BIND Primary (ns1.lab.dns)" "dig @localhost -p 5553 lab.dns SOA +short +time=3"
check_service "BIND Secondary (ns2.lab.dns)" "dig @localhost -p 5554 lab.dns SOA +short +time=3"
check_service "Unbound Resolver" "dig @localhost -p 5555 lab.dns SOA +short +time=3"
check_service "CoreDNS" "dig @localhost -p 5556 frontend.production.svc.cluster.local +short +time=3"
check_service "Web Server 1" "curl -s http://localhost:5553 > /dev/null 2>&1 || true"
check_service "Web Server 2" "curl -s http://localhost:5554 > /dev/null 2>&1 || true"

echo ""
echo -e "${GREEN}"
echo "╔══════════════════════════════════════════════════════════════════╗"
echo "║  🎉 DNS Lab is ready!                                           ║"
echo "║                                                                  ║"
echo "║  To enter the lab client shell:                                  ║"
echo "║    docker exec -it dns-client bash -l                            ║"
echo "║                                                                  ║"
echo "║  Exposed ports on localhost:                                     ║"
echo "║    BIND Primary:    5553                                         ║"
echo "║    BIND Secondary:  5554                                         ║"
echo "║    Unbound:         5555                                         ║"
echo "║    CoreDNS:         5556                                         ║"
echo "║    CoreDNS Metrics: 9153                                         ║"
echo "║                                                                  ║"
echo "║  Quick test from your host:                                      ║"
echo "║    dig @localhost -p 5553 www.lab.dns                            ║"
echo "║                                                                  ║"
echo "║  Labs are in: /labs/ (inside dns-client container)               ║"
echo "╚══════════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
