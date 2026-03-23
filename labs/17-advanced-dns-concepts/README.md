# Lab 17: Advanced DNS Concepts

## 🎯 Objective
Master Anycast vs Unicast, DNS amplification, rate limiting, EDNS, zone transfers (AXFR/IXFR), and secondary DNS.

---

## 📖 Theory

### Anycast vs Unicast
```
Unicast:                          Anycast:
1 IP → 1 Server                  1 IP → Many Servers

  Client                            Client
    │                                  │
    ▼                                  ▼
  ┌─────┐                          ┌─────┐ (nearest via BGP)
  │ S1  │                          │ S1  │  New York
  └─────┘                          │ S2  │  London
                                   │ S3  │  Tokyo
                                   └─────┘
                                   All share same IP!
```

### Zone Transfers
| Type | Description |
|------|-------------|
| **AXFR** | Full zone transfer (entire zone) |
| **IXFR** | Incremental zone transfer (only changes) |

```
Primary ──── NOTIFY ────▶ Secondary
             "Zone changed!"

Secondary ── SOA query ──▶ Primary  
             "What's your serial?"

If serial increased:
Secondary ── AXFR/IXFR ─▶ Primary
             "Give me the zone!"
```

### EDNS (Extension Mechanisms for DNS)
EDNS0 extends DNS beyond its original limits:
- **Larger UDP packets** (>512 bytes, up to 4096)
- **DNSSEC support** (DO bit)
- **Client Subnet** (ECS) for GeoDNS
- **DNS Cookie** for DDoS mitigation
- **Padding** for privacy

---

## 🧪 Hands-On Exercises

### Exercise 17.1: Zone Transfers (AXFR)
```bash
docker exec -it dns-client bash -l

# Full zone transfer (AXFR) from primary
dig @172.25.0.10 lab.dns AXFR

# This shows ALL records in the zone!
# Notice: SOA appears at start AND end (RFC requirement)

# Try zone transfer from secondary (may also work)
dig @172.25.0.11 lab.dns AXFR

# Try zone transfer from a server that shouldn't allow it
dig @172.25.0.20 lab.dns AXFR
# Should be refused (Unbound is a resolver, not authoritative)
```

### Exercise 17.2: Zone Transfer Security
```bash
# Zone transfers should be restricted!
# Our BIND config: allow-transfer { 172.25.0.11; };

# Check who can do zone transfers
# From the client (should work since we're in the same network)
dig @172.25.0.10 lab.dns AXFR +short | wc -l

# In production: restrict to specific secondary server IPs only
# Open zone transfers = information disclosure vulnerability
```

### Exercise 17.3: Secondary DNS Verification
```bash
# Verify secondary is serving the same data
echo "Primary:"
dig @172.25.0.10 www.lab.dns A +short

echo "Secondary:"
dig @172.25.0.11 www.lab.dns A +short

# Compare SOA serials (should match after zone transfer)
echo ""
echo "Primary SOA:"
dig @172.25.0.10 lab.dns SOA +short

echo "Secondary SOA:"
dig @172.25.0.11 lab.dns SOA +short

# Test all records on secondary
echo ""
echo "Secondary MX:"
dig @172.25.0.11 lab.dns MX +short

echo "Secondary TXT:"
dig @172.25.0.11 lab.dns TXT +short

echo "Secondary NS:"
dig @172.25.0.11 lab.dns NS +short
```

### Exercise 17.4: EDNS Analysis
```bash
# See EDNS in query/response
dig @172.25.0.10 www.lab.dns A +edns=0
# Look for OPT PSEUDOSECTION in output

# Check EDNS buffer size
dig @172.25.0.10 www.lab.dns A +bufsize=512
dig @172.25.0.10 www.lab.dns A +bufsize=4096

# EDNS with DNSSEC DO bit
dig @172.25.0.10 www.lab.dns A +edns=0 +dnssec
# EDNS: version: 0, flags: do (DNSSEC OK)

# Check message size
dig @172.25.0.10 lab.dns ANY +stats 2>&1 | grep "MSG SIZE"
```

### Exercise 17.5: DNS Rate Limiting
```bash
# Our BIND has rate limiting: 10 responses/second

# Generate burst of queries
echo "Sending 50 rapid queries..."
for i in $(seq 1 50); do
    dig @172.25.0.10 www.lab.dns A +short +time=1 +tries=1 2>/dev/null &
done
wait
echo "Done!"

# Some responses may be truncated or dropped (rate limited)
```

### Exercise 17.6: DNS Message Format
```bash
# View raw DNS message structure
dig @172.25.0.10 www.lab.dns A +all

# DNS Message Sections:
# HEADER:     QR, Opcode, AA, TC, RD, RA, Z, RCODE
# QUESTION:   What we asked
# ANSWER:     The response records
# AUTHORITY:  NS records for the zone
# ADDITIONAL: Extra helpful records (OPT/EDNS, glue)

# Check TC (TruncatIon) flag - forces TCP retry
dig @172.25.0.10 lab.dns ANY +bufsize=512 +ignore
# If response > buffer → TC=1 → client retries with TCP
```

### Exercise 17.7: DNS over TCP
```bash
# Force TCP (normally DNS uses UDP)
dig @172.25.0.10 www.lab.dns A +tcp

# Zone transfers ALWAYS use TCP
dig @172.25.0.10 lab.dns AXFR +tcp

# When is TCP used?
# 1. Response > 512 bytes (or EDNS buffer)
# 2. Zone transfers (AXFR/IXFR)
# 3. TC bit set in UDP response
# 4. DNS over TLS (DoT)
```

---

## 📝 Key Takeaways
- **Anycast**: Same IP on multiple servers, BGP routes to nearest
- **AXFR/IXFR**: Full/incremental zone transfers between primary and secondary
- **Always restrict zone transfers** — open AXFR = info leak
- **EDNS0**: Allows larger packets, DNSSEC, client subnet
- DNS uses UDP by default, TCP for large responses and zone transfers
- Rate limiting protects against DNS amplification attacks
