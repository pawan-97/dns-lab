# Lab 19: DNS Monitoring & Observability

## 🎯 Objective
Monitor DNS with query logs, latency metrics, success/failure rates, and alerting strategies.

---

## 📖 Theory

### DNS Observability Stack
```
┌────────────────────────────────────────────────────────┐
│              DNS Monitoring Layers                      │
├────────────────────────────────────────────────────────┤
│                                                         │
│  📊 Metrics (quantitative)                              │
│     - Query rate (QPS)                                  │
│     - Response latency (p50, p95, p99)                  │
│     - Cache hit ratio                                   │
│     - Error rates by RCODE                              │
│     - Zone transfer success/failure                     │
│                                                         │
│  📋 Logs (qualitative)                                  │
│     - Query logs (who asked what)                       │
│     - Error logs (SERVFAIL, NXDOMAIN)                   │
│     - Zone update logs                                  │
│     - Security events                                   │
│                                                         │
│  🔔 Alerts                                              │
│     - DNS server unreachable                            │
│     - High error rate                                   │
│     - Zone transfer failure                             │
│     - DNSSEC validation errors                          │
│     - Latency spike                                     │
│                                                         │
│  🔍 Traces                                              │
│     - Full resolution path tracing                      │
│     - Upstream dependency mapping                       │
│                                                         │
└────────────────────────────────────────────────────────┘
```

### Key Metrics to Monitor

| Metric | Description | Alert Threshold |
|--------|-------------|-----------------|
| `dns_queries_total` | Total queries | Sudden drop = problem |
| `dns_response_latency_ms` | Query duration | p99 > 100ms |
| `dns_cache_hit_ratio` | Cache effectiveness | < 50% |
| `dns_errors_total` | Errors by type | SERVFAIL spike |
| `dns_zone_serial` | Zone version | Mismatch primary/secondary |
| `dns_server_up` | Server health | Any server down |

---

## 🧪 Hands-On Exercises

### Exercise 19.1: BIND Query Logs
```bash
# View BIND query logs from primary server
docker exec bind-primary cat /var/cache/bind/query.log 2>/dev/null | tail -30

# Generate some queries to create log entries
for domain in www.lab.dns mail.lab.dns ns1.lab.dns app.lab.dns; do
    dig @172.25.0.10 $domain A +short > /dev/null
done

# View updated logs
docker exec bind-primary cat /var/cache/bind/query.log 2>/dev/null | tail -30

# Key log fields:
# Timestamp | Client IP | Query Name | Query Type | Result
```

### Exercise 19.2: BIND Named Logs
```bash
# View BIND server logs (zone loads, transfers, errors)
docker exec bind-primary cat /var/cache/bind/named.log 2>/dev/null | tail -30

# Look for:
# - Zone load events
# - Zone transfer (NOTIFY/AXFR) events
# - Error messages
# - Rate limiting events
```

### Exercise 19.3: CoreDNS Prometheus Metrics
```bash
docker exec -it dns-client bash -l

# CoreDNS exposes Prometheus metrics on port 9153
curl -s http://172.25.0.30:9153/metrics | head -50

# Key metrics:
echo ""
echo "=== Total Requests ==="
curl -s http://172.25.0.30:9153/metrics | grep "coredns_dns_requests_total"

echo ""
echo "=== Response Codes ==="
curl -s http://172.25.0.30:9153/metrics | grep "coredns_dns_responses_total"

echo ""
echo "=== Cache Stats ==="
curl -s http://172.25.0.30:9153/metrics | grep "coredns_cache"

echo ""
echo "=== Forward Stats ==="
curl -s http://172.25.0.30:9153/metrics | grep "coredns_forward"
```

### Exercise 19.4: Generate Query Load and Observe Metrics
```bash
# Generate queries to CoreDNS
for i in $(seq 1 50); do
    dig @172.25.0.30 frontend.production.svc.cluster.local A +short > /dev/null
    dig @172.25.0.30 nonexistent.cluster.local A +short 2>/dev/null
done

# Check metrics again
echo "=== After load test ==="
curl -s http://172.25.0.30:9153/metrics | grep "coredns_dns_requests_total" | tail -5
curl -s http://172.25.0.30:9153/metrics | grep "coredns_dns_responses_total" | tail -5
```

### Exercise 19.5: DNS Health Check Script
```bash
# Comprehensive health check
echo "╔══════════════════════════════════════════╗"
echo "║       DNS Infrastructure Health          ║"
echo "╚══════════════════════════════════════════╝"

check_dns() {
    local name=$1 server=$2 query=$3
    local start=$(date +%s%N)
    local result=$(dig @$server $query A +short +time=3 2>/dev/null)
    local end=$(date +%s%N)
    local latency=$(( (end - start) / 1000000 ))
    
    if [ -n "$result" ]; then
        echo "  ✅ $name: ${latency}ms - $result"
    else
        echo "  ❌ $name: FAILED"
    fi
}

echo ""
echo "── Server Availability ──"
check_dns "BIND Primary" "172.25.0.10" "www.lab.dns"
check_dns "BIND Secondary" "172.25.0.11" "www.lab.dns"
check_dns "Unbound Resolver" "172.25.0.20" "www.lab.dns"
check_dns "CoreDNS" "172.25.0.30" "frontend.production.svc.cluster.local"

echo ""
echo "── Zone Consistency ──"
P_SERIAL=$(dig @172.25.0.10 lab.dns SOA +short | awk '{print $3}')
S_SERIAL=$(dig @172.25.0.11 lab.dns SOA +short | awk '{print $3}')
echo "  Primary serial:   $P_SERIAL"
echo "  Secondary serial: $S_SERIAL"
if [ "$P_SERIAL" = "$S_SERIAL" ]; then
    echo "  ✅ Serials match"
else
    echo "  ❌ Serial mismatch! Zone transfer needed"
fi

echo ""
echo "── DNS Error Test ──"
NXDOMAIN=$(dig @172.25.0.10 nonexistent.lab.dns A +short 2>&1)
if [ -z "$NXDOMAIN" ]; then
    echo "  ✅ NXDOMAIN handled correctly"
else
    echo "  ⚠️  Unexpected response for nonexistent domain"
fi
```

### Exercise 19.6: DNS Monitor Health Logs
```bash
# Check our DNS monitor container
docker exec dns-monitor cat /var/log/dns/health.log 2>/dev/null | tail -20
docker exec dns-monitor cat /var/log/dns/monitor.log 2>/dev/null | tail -10
```

### Exercise 19.7: DNS Latency Measurement
```bash
# Measure latency across different servers
echo "DNS Latency Comparison:"
echo ""

measure_latency() {
    local name=$1 server=$2 query=$3
    local total=0
    local count=10
    
    for i in $(seq 1 $count); do
        local time=$(dig @$server $query A +stats 2>&1 | grep "Query time" | awk '{print $4}')
        total=$((total + time))
    done
    
    local avg=$((total / count))
    echo "  $name: avg ${avg}ms ($count queries)"
}

measure_latency "BIND (authoritative)" "172.25.0.10" "www.lab.dns"
measure_latency "Unbound (cached)" "172.25.0.20" "www.lab.dns"
measure_latency "CoreDNS (cached)" "172.25.0.30" "www.lab.dns"
```

---

## 📝 Key Takeaways
- Monitor **QPS**, **latency**, **cache hit ratio**, and **error rates**
- BIND query logs show who asked what (useful for debugging)
- CoreDNS Prometheus metrics are ideal for Kubernetes monitoring
- **SOA serial mismatch** between primary/secondary = zone transfer issue
- Set up alerts for: server down, SERVFAIL spike, high latency, serial mismatch
- Regular health checks should verify both availability and data consistency
