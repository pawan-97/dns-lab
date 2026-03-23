#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# DNS Lab - Validate all exercises from inside dns-client container
# Run: docker exec -it dns-client bash /scripts/validate-lab.sh
# ─────────────────────────────────────────────────────────────────────────────

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'
PASS=0
FAIL=0

test_dns() {
    local desc=$1
    local cmd=$2
    local expected=$3
    
    result=$(eval "$cmd" 2>/dev/null)
    if echo "$result" | grep -q "$expected"; then
        echo -e "  ${GREEN}✅ PASS${NC}: $desc"
        ((PASS++))
    else
        echo -e "  ${RED}❌ FAIL${NC}: $desc"
        echo -e "    Expected: $expected"
        echo -e "    Got: $result"
        ((FAIL++))
    fi
}

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  🧪 DNS Lab Validation Suite"
echo "═══════════════════════════════════════════════════════════════"
echo ""

echo "── A Records ──"
test_dns "www.lab.dns resolves" "dig @172.25.0.10 www.lab.dns A +short" "172.25.0.50"
test_dns "ns1.lab.dns resolves" "dig @172.25.0.10 ns1.lab.dns A +short" "172.25.0.10"
test_dns "mail.lab.dns resolves" "dig @172.25.0.10 mail.lab.dns A +short" "172.25.0.60"

echo ""
echo "── AAAA Records ──"
test_dns "www.lab.dns IPv6" "dig @172.25.0.10 www.lab.dns AAAA +short" "fd00:25::50"

echo ""
echo "── CNAME Records ──"
test_dns "web.lab.dns CNAME" "dig @172.25.0.10 web.lab.dns CNAME +short" "www.lab.dns"
test_dns "blog.lab.dns CNAME" "dig @172.25.0.10 blog.lab.dns CNAME +short" "www.lab.dns"

echo ""
echo "── MX Records ──"
test_dns "lab.dns MX" "dig @172.25.0.10 lab.dns MX +short" "mail.lab.dns"

echo ""
echo "── TXT Records ──"
test_dns "SPF record" "dig @172.25.0.10 lab.dns TXT +short" "v=spf1"
test_dns "DMARC record" "dig @172.25.0.10 _dmarc.lab.dns TXT +short" "v=DMARC1"

echo ""
echo "── SRV Records ──"
test_dns "HTTP SRV" "dig @172.25.0.10 _http._tcp.lab.dns SRV +short" "www.lab.dns"

echo ""
echo "── SOA Record ──"
test_dns "SOA record" "dig @172.25.0.10 lab.dns SOA +short" "ns1.lab.dns"

echo ""
echo "── NS Records ──"
test_dns "NS records" "dig @172.25.0.10 lab.dns NS +short" "ns1.lab.dns"

echo ""
echo "── PTR Records (Reverse DNS) ──"
test_dns "Reverse 172.25.0.50" "dig @172.25.0.10 -x 172.25.0.50 +short" "www.lab.dns"

echo ""
echo "── CAA Records ──"
test_dns "CAA record" "dig @172.25.0.10 lab.dns CAA +short" "letsencrypt.org"

echo ""
echo "── Resolver (Unbound) ──"
test_dns "Unbound resolves lab.dns" "dig @172.25.0.20 www.lab.dns A +short" "172.25.0.50"

echo ""
echo "── CoreDNS (Kubernetes) ──"
test_dns "K8s service DNS" "dig @172.25.0.30 frontend.production.svc.cluster.local +short" "10.96.1.10"
test_dns "K8s headless service" "dig @172.25.0.30 database-headless.production.svc.cluster.local +short" "10.244.0"

echo ""
echo "── Secondary DNS ──"
test_dns "Secondary serves lab.dns" "dig @172.25.0.11 www.lab.dns A +short" "172.25.0.50"

echo ""
echo "── Email Zone ──"
test_dns "Mail MX records" "dig @172.25.0.10 mail-lab.dns MX +short" "mx1.mail-lab.dns"
test_dns "DKIM record" "dig @172.25.0.10 default._domainkey.mail-lab.dns TXT +short" "v=DKIM1"

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo -e "  Results: ${GREEN}$PASS passed${NC}, ${RED}$FAIL failed${NC}"
echo "═══════════════════════════════════════════════════════════════"
echo ""
