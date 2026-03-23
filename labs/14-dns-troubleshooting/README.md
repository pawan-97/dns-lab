# Lab 14: DNS Troubleshooting (SRE GOLD)

## 🎯 Objective
Master DNS troubleshooting tools (dig, nslookup, host) and debug common DNS failures.

---

## 📖 Theory

### DNS Response Codes
| RCODE | Name | Meaning |
|-------|------|---------|
| 0 | NOERROR | Success |
| 1 | FORMERR | Format error in query |
| 2 | SERVFAIL | Server failed to process |
| 3 | NXDOMAIN | Name does not exist |
| 4 | NOTIMP | Not implemented |
| 5 | REFUSED | Server refuses to answer |

### Troubleshooting Decision Tree
```
DNS issue?
├── NXDOMAIN?
│   ├── Typo in domain name?
│   ├── Domain expired?
│   ├── NS delegation broken?
│   └── Record not created yet?
├── SERVFAIL?
│   ├── Authoritative server down?
│   ├── DNSSEC validation failure?
│   ├── Zone file syntax error?
│   └── Network connectivity issue?
├── REFUSED?
│   ├── ACL blocking your IP?
│   ├── Recursion disabled?
│   └── Zone not configured?
├── Wrong answer?
│   ├── Stale cache? (TTL)
│   ├── Wrong NS delegation?
│   └── Split-brain DNS?
└── Timeout?
    ├── Firewall blocking UDP/53?
    ├── Server unreachable?
    └── Network partition?
```

---

## 🧪 Hands-On Exercises

### Exercise 14.1: Master the `dig` Command
```bash
docker exec -it dns-client bash -l

# ── Basic dig usage ──
dig @172.25.0.10 www.lab.dns A

# ── Short answer only ──
dig @172.25.0.10 www.lab.dns A +short

# ── Show specific sections ──
dig @172.25.0.10 lab.dns NS +noall +answer
dig @172.25.0.10 lab.dns NS +noall +authority
dig @172.25.0.10 lab.dns NS +noall +additional

# ── Show all sections ──
dig @172.25.0.10 lab.dns ANY +all

# ── Multiline SOA ──
dig @172.25.0.10 lab.dns SOA +multiline

# ── Query stats ──
dig @172.25.0.10 www.lab.dns A +stats

# ── Reverse lookup ──
dig @172.25.0.10 -x 172.25.0.50

# ── Trace resolution ──
dig www.google.com +trace

# ── Specify TCP (for large responses or testing) ──
dig @172.25.0.10 lab.dns AXFR +tcp
```

### Exercise 14.2: Master `nslookup`
```bash
# ── Basic nslookup ──
nslookup www.lab.dns 172.25.0.10

# ── Specify record type ──
nslookup -type=MX lab.dns 172.25.0.10
nslookup -type=TXT lab.dns 172.25.0.10
nslookup -type=NS lab.dns 172.25.0.10
nslookup -type=SOA lab.dns 172.25.0.10

# ── Reverse lookup ──
nslookup 172.25.0.50 172.25.0.10

# ── Debug mode ──
nslookup -debug www.lab.dns 172.25.0.10
```

### Exercise 14.3: Master `host` Command
```bash
# ── Simple host lookup ──
host www.lab.dns 172.25.0.10

# ── Verbose output ──
host -v www.lab.dns 172.25.0.10

# ── Specific record type ──
host -t MX lab.dns 172.25.0.10
host -t TXT lab.dns 172.25.0.10
host -t NS lab.dns 172.25.0.10

# ── Reverse lookup ──
host 172.25.0.50 172.25.0.10
```

### Exercise 14.4: Troubleshoot NXDOMAIN
```bash
# ── Scenario: Domain not found ──
dig @172.25.0.10 nonexistent.lab.dns A
# Status: NXDOMAIN

# Step 1: Is the name correct?
echo "Checking: nonexistent.lab.dns"

# Step 2: Does the zone exist?
dig @172.25.0.10 lab.dns SOA +short
# If SOA exists → zone is valid, record just doesn't exist

# Step 3: Check NS delegation
dig @172.25.0.10 lab.dns NS +short

# Step 4: Query authoritative directly
dig @172.25.0.10 www.lab.dns A +short
# This works → BIND is fine, "nonexistent" just doesn't exist in zone
```

### Exercise 14.5: Troubleshoot SERVFAIL
```bash
# ── Scenario: Server failure ──
# SERVFAIL usually means the authoritative server has an issue

# Step 1: Can you reach the authoritative server?
dig @172.25.0.10 lab.dns SOA +short +time=3
# If timeout → server unreachable

# Step 2: Check if it's a DNSSEC issue
dig @172.25.0.20 dnssec-failed.org A 2>/dev/null
# DNSSEC validation failure → SERVFAIL

# Step 3: Try with DNSSEC validation disabled
dig @172.25.0.20 dnssec-failed.org A +cd 2>/dev/null
# +cd (check disabled) → may return answer if it's a DNSSEC issue
```

### Exercise 14.6: Troubleshoot Propagation Delays
```bash
# ── Scenario: Different servers return different answers ──

# Compare authoritative vs resolver
echo "Authoritative (BIND Primary):"
dig @172.25.0.10 www.lab.dns A +short

echo "Authoritative (BIND Secondary):"
dig @172.25.0.11 www.lab.dns A +short

echo "Resolver (Unbound):"
dig @172.25.0.20 www.lab.dns A +short

# Check SOA serials (must match for zone transfer success)
echo ""
echo "Primary SOA serial:"
dig @172.25.0.10 lab.dns SOA +short | awk '{print $3}'

echo "Secondary SOA serial:"
dig @172.25.0.11 lab.dns SOA +short | awk '{print $3}'
# If serials differ → zone transfer hasn't completed
```

### Exercise 14.7: Troubleshoot Wrong NS Delegation
```bash
# ── Scenario: NS records point to wrong server ──

# Step 1: Check what NS records say
dig @172.25.0.10 lab.dns NS +short

# Step 2: Try querying each NS individually
for ns in $(dig @172.25.0.10 lab.dns NS +short); do
    IP=$(dig @172.25.0.10 $ns A +short)
    echo "NS: $ns ($IP)"
    dig @$IP www.lab.dns A +short 2>/dev/null || echo "  → UNREACHABLE"
done
```

### Exercise 14.8: Troubleshoot TTL Issues
```bash
# ── Scenario: Stale cached data ──

# Check TTL on cached response
dig @172.25.0.20 www.lab.dns A +noall +answer
# If TTL is counting down → it's cached
# If TTL equals zone TTL → fresh response

# Wait and check again
sleep 5
dig @172.25.0.20 www.lab.dns A +noall +answer
# TTL decreased = cached response
```

### Exercise 14.9: Split-Brain DNS Detection
```bash
# ── Scenario: Internal vs external DNS returns different answers ──

# Query via "public" network
dig @172.25.0.10 www.lab.dns A +short

# Check internal zone
dig @172.25.0.10 db.internal.lab.dns A +short
dig @172.25.0.10 redis.internal.lab.dns A +short

# These internal records are ONLY in the internal zone
# External clients shouldn't see them
```

### Exercise 14.10: Comprehensive DNS Audit Script
```bash
# Full DNS audit for a domain
DOMAIN="lab.dns"
SERVER="172.25.0.10"

echo "╔══════════════════════════════════════════╗"
echo "║  DNS Audit: $DOMAIN"
echo "╚══════════════════════════════════════════╝"

echo ""
echo "── SOA ──"
dig @$SERVER $DOMAIN SOA +short

echo ""
echo "── NS Records ──"
dig @$SERVER $DOMAIN NS +short

echo ""
echo "── A Records ──"
dig @$SERVER www.$DOMAIN A +short

echo ""
echo "── MX Records ──"
dig @$SERVER $DOMAIN MX +short

echo ""
echo "── TXT Records ──"
dig @$SERVER $DOMAIN TXT +short

echo ""
echo "── CAA Records ──"
dig @$SERVER $DOMAIN CAA +short

echo ""
echo "── NS Health ──"
for ns in $(dig @$SERVER $DOMAIN NS +short); do
    IP=$(dig @$SERVER $ns A +short)
    if dig @$IP $DOMAIN SOA +short +time=3 > /dev/null 2>&1; then
        echo "  ✅ $ns ($IP)"
    else
        echo "  ❌ $ns ($IP)"
    fi
done
```

---

## 📝 Key Takeaways
- **dig** is the most powerful DNS tool (use `+trace`, `+short`, `+all`)
- **NXDOMAIN**: Name doesn't exist — check spelling, zone, NS delegation
- **SERVFAIL**: Server error — check connectivity, DNSSEC, zone config
- **REFUSED**: Access denied — check ACLs, recursion settings
- Compare SOA serials to verify zone transfer status
- Always check both authoritative AND recursive resolvers when debugging
- **FCrDNS** validation catches misconfigured reverse DNS
