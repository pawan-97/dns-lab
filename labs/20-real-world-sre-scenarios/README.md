# Lab 20: Real-World SRE Scenarios

## 🎯 Objective
Practice diagnosing and resolving real-world DNS incidents that SREs face in production.

---

## 📖 Theory

### SRE DNS Incident Categories
```
┌────────────────────────────────────────────────────────┐
│           Top DNS Incidents for SREs                    │
├────────────────────────────────────────────────────────┤
│                                                         │
│  🔴 P1 - Complete service outage                        │
│     Domain not resolving at all                         │
│     All customers affected                              │
│                                                         │
│  🟠 P2 - Partial degradation                            │
│     Some users affected (regional/resolver-specific)    │
│     SSL/email issues due to DNS                         │
│                                                         │
│  🟡 P3 - Intermittent issues                            │
│     Sporadic failures, cache-related                    │
│     Performance degradation                             │
│                                                         │
└────────────────────────────────────────────────────────┘
```

---

## 🧪 Hands-On Scenarios

### Scenario 20.1: 🔴 "Website is Down! Domain Not Resolving"
```bash
docker exec -it dns-client bash -l

# Incident: Users report www.lab.dns is not loading
# Step 1: Verify the issue
dig @172.25.0.20 www.lab.dns A +short
# If empty or NXDOMAIN → problem confirmed

# Step 2: Check authoritative directly
dig @172.25.0.10 www.lab.dns A +short
# If this works → problem is with resolver/caching
# If this fails → problem is with authoritative server

# Step 3: Check if BIND is running
dig @172.25.0.10 lab.dns SOA +short
# If SOA works → server is up, maybe the specific record is missing

# Step 4: Check NS delegation
dig @172.25.0.10 lab.dns NS +short
# Are NS records correct?

# Step 5: Verify each NS responds
for ns_ip in 172.25.0.10 172.25.0.11; do
    echo "NS $ns_ip:"
    dig @$ns_ip www.lab.dns A +short +time=3 2>/dev/null || echo "  UNREACHABLE"
done

# Resolution: Identify root cause and fix
echo ""
echo "Checklist:"
echo "  [ ] DNS server running?"
echo "  [ ] Zone file valid?"
echo "  [ ] Record exists?"
echo "  [ ] NS delegation correct?"
echo "  [ ] Network connectivity?"
```

### Scenario 20.2: 🟠 "SSL Certificate Validation Failing"
```bash
# Incident: SSL certificate can't be issued/renewed

# Step 1: Check CAA records (restrict which CAs can issue)
dig @172.25.0.10 lab.dns CAA +noall +answer

# Are the CAA records allowing your CA?
# If CAA says "issue letsencrypt.org" but you're using DigiCert → FAIL

# Step 2: Check if domain resolves (CA needs to verify)
dig @172.25.0.10 www.lab.dns A +short

# Step 3: Check TXT records for ACME challenge
dig @172.25.0.10 _acme-challenge.www.lab.dns TXT +short
# Let's Encrypt uses TXT records for domain validation

# Step 4: Check if the challenge propagated
dig @8.8.8.8 _acme-challenge.www.lab.dns TXT +short 2>/dev/null
# CA resolvers might not see the record yet (TTL issue)

echo ""
echo "Common SSL+DNS issues:"
echo "  1. CAA record blocking your CA"
echo "  2. ACME challenge TXT not created/propagated"
echo "  3. DNS resolution failure from CA's perspective"
echo "  4. CNAME at wrong level preventing validation"
```

### Scenario 20.3: 🟠 "Email Going to Spam"
```bash
# Incident: Customer emails landing in spam folders

# Step 1: Check MX records
echo "=== MX Records ==="
dig @172.25.0.10 lab.dns MX +noall +answer

# Step 2: Check SPF
echo ""
echo "=== SPF ==="
dig @172.25.0.10 lab.dns TXT +short | grep spf
# Missing SPF? → emails fail sender verification

# Step 3: Check DKIM
echo ""
echo "=== DKIM ==="
dig @172.25.0.10 dkim._domainkey.lab.dns TXT +short
# Missing or invalid DKIM? → emails fail signature check

# Step 4: Check DMARC
echo ""
echo "=== DMARC ==="
dig @172.25.0.10 _dmarc.lab.dns TXT +short
# p=none (monitor) → won't help with spam
# p=reject → good for security but check alignment

# Step 5: Check reverse DNS
echo ""
echo "=== Reverse DNS ==="
dig @172.25.0.10 -x 172.25.0.60 +short
# No PTR → many receivers will reject

# Step 6: FCrDNS check
echo ""
echo "=== FCrDNS ==="
PTR=$(dig @172.25.0.10 -x 172.25.0.60 +short)
FWD=$(dig @172.25.0.10 $PTR A +short)
echo "PTR: 172.25.0.60 → $PTR"
echo "Forward: $PTR → $FWD"
[ "172.25.0.60" = "$FWD" ] && echo "✅ FCrDNS PASS" || echo "❌ FCrDNS FAIL"

echo ""
echo "Email deliverability checklist:"
echo "  [ ] MX records present and valid?"
echo "  [ ] SPF record configured (with correct IPs)?"
echo "  [ ] DKIM record published (matching keys)?"
echo "  [ ] DMARC policy set (not just 'none')?"
echo "  [ ] PTR record exists for mail server IP?"
echo "  [ ] FCrDNS passes (PTR matches forward)?"
```

### Scenario 20.4: 🔴 "Kubernetes Service Not Resolving"
```bash
# Incident: Pod can't reach backend-api service

# Step 1: Is CoreDNS running?
dig @172.25.0.30 kubernetes.default.svc.cluster.local A +short
# If this fails → CoreDNS is down!

# Step 2: Check the specific service DNS
dig @172.25.0.30 backend-api.production.svc.cluster.local A +short
# NXDOMAIN → Service doesn't exist in DNS
# NOERROR with IP → DNS is fine, problem is elsewhere

# Step 3: Check if it's a namespace issue
dig @172.25.0.30 backend-api.default.svc.cluster.local A +short
# Wrong namespace? Common mistake!

# Step 4: Check headless service resolution
dig @172.25.0.30 database-headless.production.svc.cluster.local A +short
# Should return pod IPs, not ClusterIP

# Step 5: Check search domains
echo "In a pod, these should all work:"
echo "  backend-api                              (+ search domains)"
echo "  backend-api.production                   (+ search domains)"
echo "  backend-api.production.svc               (+ search domains)"
echo "  backend-api.production.svc.cluster.local (FQDN)"

# Step 6: Check CoreDNS metrics for errors
curl -s http://172.25.0.30:9153/metrics | grep -E "coredns_dns_responses.*NXDOMAIN"
curl -s http://172.25.0.30:9153/metrics | grep -E "coredns_dns_responses.*SERVFAIL"

echo ""
echo "K8s DNS troubleshooting checklist:"
echo "  [ ] CoreDNS pods running?"
echo "  [ ] Service exists (kubectl get svc)?"
echo "  [ ] Correct namespace?"
echo "  [ ] Endpoints exist (kubectl get endpoints)?"
echo "  [ ] Pod's /etc/resolv.conf correct?"
echo "  [ ] DNS policy correct (ClusterFirst)?"
```

### Scenario 20.5: 🟡 "DNS Outage Impact Analysis"
```bash
# Scenario: Your primary DNS server went down for 30 minutes
# What's the blast radius?

echo "╔══════════════════════════════════════════╗"
echo "║  DNS Outage Impact Analysis              ║"
echo "╚══════════════════════════════════════════╝"

echo ""
echo "── Failover Assessment ──"

# Secondary NS available?
echo "Secondary NS:"
dig @172.25.0.11 www.lab.dns A +short +time=3 2>/dev/null && \
    echo "  ✅ Secondary is serving" || echo "  ❌ Secondary also down!"

# SOA parameters determine impact duration
echo ""
echo "── SOA Parameters ──"
dig @172.25.0.10 lab.dns SOA +multiline 2>/dev/null | grep -E "refresh|retry|expire"

echo ""
echo "── Impact Analysis ──"
echo "If PRIMARY is down:"
echo "  • Cached records: Still work until TTL expires"
echo "  • The secondary: Continues serving for EXPIRE duration"
echo "  • New records: Cannot be added until primary is back"
echo "  • Zone transfers: Will fail (retry every RETRY seconds)"

echo ""
echo "If ALL nameservers are down:"
echo "  • Cached records: Work until TTL expires"
echo "  • After TTL: SERVFAIL for all queries"
echo "  • Impact: Complete service outage"

echo ""
echo "── Resolver Cache Buffer ──"
echo "Records with TTL=3600: Up to 1 hour of cached service"
echo "Records with TTL=86400: Up to 24 hours of cached service"
echo "Records with TTL=60: Only 1 minute of buffer!"
```

### Scenario 20.6: 🟡 "Intermittent DNS Failures"
```bash
# Scenario: Some users intermittently can't resolve your domain

# Step 1: Check all nameservers are consistent
echo "=== Consistency Check ==="
for server in 172.25.0.10 172.25.0.11; do
    echo "Server $server:"
    echo "  SOA: $(dig @$server lab.dns SOA +short | awk '{print $3}')"
    echo "  www: $(dig @$server www.lab.dns A +short)"
    echo "  MX:  $(dig @$server lab.dns MX +short)"
done

# Step 2: Check for TTL issues
echo ""
echo "=== TTL Check ==="
dig @172.25.0.20 www.lab.dns A +noall +answer

# Step 3: Simulate multiple resolver checks
echo ""
echo "=== Multi-Resolver Check ==="
for resolver in 172.25.0.20 172.25.0.30 8.8.8.8 1.1.1.1; do
    result=$(dig @$resolver www.lab.dns A +short +time=3 2>/dev/null)
    echo "  $resolver → ${result:-FAILED}"
done
```

### Scenario 20.7: Full Incident Response Playbook
```bash
cat << 'EOF'
╔══════════════════════════════════════════════════════════╗
║         DNS Incident Response Playbook                   ║
╚══════════════════════════════════════════════════════════╝

1. DETECT
   - Alert fires: DNS error rate > threshold
   - Customer report: "site is down"
   - Monitoring: DNS latency spike

2. TRIAGE (first 5 minutes)
   a. Is it TOTAL or PARTIAL outage?
      dig @<auth-server> <domain> SOA +short
   b. Which record types affected?
      dig @<auth-server> <domain> A/MX/CNAME +short
   c. Is it one server or all?
      Test each NS individually

3. DIAGNOSE (5-15 minutes)
   a. Check authoritative servers directly
   b. Compare primary vs secondary
   c. Check zone file for errors
   d. Check NS delegation at registrar
   e. Review recent changes (git log)

4. MITIGATE (ASAP)
   a. If primary down → verify secondary is serving
   b. If zone file broken → rollback last change
   c. If NS delegation wrong → fix at registrar
   d. If DNS provider down → failover to backup

5. RESOLVE
   a. Apply permanent fix
   b. Verify all records resolve correctly
   c. Monitor for 30 minutes post-fix

6. POST-MORTEM
   a. Timeline of events
   b. Root cause analysis
   c. Action items to prevent recurrence
   d. Update runbooks
EOF
```

---

## 📝 Key Takeaways
- **Domain not resolving**: Check NS delegation, authoritative server, zone file
- **SSL failing**: Check CAA records, ACME TXT records, DNS propagation
- **Email spam**: Verify SPF, DKIM, DMARC, PTR, and FCrDNS
- **K8s DNS issues**: Check CoreDNS, namespace, search domains, DNS policy
- **DNS outage**: Secondary NS + cached records provide a buffer
- Always have a **DNS incident response playbook** ready
- **Post-mortem** every DNS incident — they affect everything
