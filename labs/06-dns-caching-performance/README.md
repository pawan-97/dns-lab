# Lab 06: DNS Caching & Performance

## 🎯 Objective
Master TTL tuning, understand cache poisoning, resolver vs browser caching, and DNS performance optimization.

---

## 📖 Theory

### Caching Layers
```
┌─────────────────────────────────────────────────────┐
│                  DNS Caching Layers                   │
├─────────────────────────────────────────────────────┤
│                                                       │
│  ┌─────────────────┐                                  │
│  │ Browser Cache    │  Chrome: chrome://net-internals  │
│  │ (seconds-minutes)│  Firefox: about:networking       │
│  └────────┬────────┘                                  │
│           ▼                                           │
│  ┌─────────────────┐                                  │
│  │ OS DNS Cache     │  macOS: mDNSResponder            │
│  │ (minutes)       │  Linux: systemd-resolved          │
│  └────────┬────────┘  Windows: DNS Client service      │
│           ▼                                           │
│  ┌─────────────────┐                                  │
│  │ Resolver Cache   │  ISP DNS / 8.8.8.8 / Unbound   │
│  │ (TTL-based)     │  Honors record TTL               │
│  └────────┬────────┘                                  │
│           ▼                                           │
│  ┌─────────────────┐                                  │
│  │ CDN DNS Cache    │  Cloudflare, Akamai edge        │
│  │ (TTL-based)     │  Anycast + edge caching          │
│  └─────────────────┘                                  │
│                                                       │
└─────────────────────────────────────────────────────┘
```

### TTL Tuning Strategies

| Scenario | Recommended TTL | Why |
|----------|----------------|-----|
| Static infrastructure | 86400 (24h) | Rarely changes, reduce query load |
| Pre-migration | 300 (5min) | Lower before changes for fast rollback |
| During migration | 60 (1min) | Quick propagation during cutover |
| Load-balanced | 60-300 | Frequent IP changes |
| Default | 3600 (1h) | Good balance for most cases |

### Cache Poisoning
An attacker injects false DNS data into a resolver's cache:
```
1. Attacker sends flood of forged responses
2. If resolver accepts one → poisoned cache
3. Users get directed to attacker's server

Mitigations:
- DNSSEC (cryptographic validation)
- Source port randomization
- Query ID randomization
- 0x20 encoding (randomize case in queries)
```

---

## 🧪 Hands-On Exercises

### Exercise 6.1: Observe TTL Countdown
```bash
docker exec -it dns-client bash -l

# First query - gets full TTL from authoritative
dig @172.25.0.20 www.lab.dns A +noall +answer
# TTL = 3600 (or close to it)

# Wait and query again - TTL decreases
sleep 10
dig @172.25.0.20 www.lab.dns A +noall +answer
# TTL ≈ 3590

# Compare different TTL values in the zone
dig @172.25.0.10 fast.lab.dns A +noall +answer  # Low TTL (60)
dig @172.25.0.10 slow.lab.dns A +noall +answer  # High TTL (86400)
dig @172.25.0.10 www.lab.dns A +noall +answer    # Normal TTL (3600)
```

### Exercise 6.2: Cache Hit vs Cache Miss Timing
```bash
# Flush cache conceptually by querying something new

# Cold cache (first query for a domain)
dig @172.25.0.20 www.example.com +stats 2>&1 | grep "Query time"
# Expect: higher query time (recursive resolution needed)

# Warm cache (second query)
dig @172.25.0.20 www.example.com +stats 2>&1 | grep "Query time"
# Expect: 0 msec (served from cache!)

# Compare authoritative (never cached)
dig @172.25.0.10 www.lab.dns +stats 2>&1 | grep "Query time"
# Authoritative always processes the query (no caching layer)
```

### Exercise 6.3: TTL Impact on Propagation
```bash
# Simulate a migration scenario:
# 1. Query the current record
dig @172.25.0.20 fast.lab.dns A +noall +answer
# fast.lab.dns has 60s TTL → changes propagate in ~1 minute

dig @172.25.0.20 slow.lab.dns A +noall +answer
# slow.lab.dns has 86400s TTL → changes take up to 24 hours!

# This is why you LOWER TTL before migrations:
# Step 1: Lower TTL from 86400 → 300 (wait 24h for old TTL to expire)
# Step 2: Make the DNS change
# Step 3: New record propagates within 5 minutes
# Step 4: After stabilization, raise TTL back
```

### Exercise 6.4: Negative Caching
```bash
# Query non-existent domain
dig @172.25.0.20 doesnotexist.lab.dns A

# Status: NXDOMAIN
# Check the SOA in AUTHORITY section - MINIMUM TTL = negative cache TTL
# This NXDOMAIN is cached for that duration

# Query again - faster (cached NXDOMAIN)
dig @172.25.0.20 doesnotexist.lab.dns A +stats 2>&1 | grep "Query time"
```

### Exercise 6.5: Resolver Cache Behavior
```bash
# Query through resolver - populates cache
dig @172.25.0.20 www.lab.dns A +short

# Query through resolver with +cd (check disabled) flag
dig @172.25.0.20 www.lab.dns A +cd +comments

# Check if response is from cache (TTL < original)
dig @172.25.0.20 www.lab.dns A +noall +answer
# If TTL < 3600, it's a cached response
```

### Exercise 6.6: CDN DNS Behavior
```bash
# CDNs use low TTLs and GeoDNS
dig www.cloudflare.com A +short
# Returns IP close to your location

# CloudFlare typically uses 300s TTL
dig www.cloudflare.com A +noall +answer

# Akamai uses even lower TTLs
dig www.akamai.com A +noall +answer

# Google uses ~300s TTL
dig www.google.com A +noall +answer
```

---

## 📝 Key Takeaways
- DNS caching happens at 4 layers: browser → OS → resolver → CDN
- **Lower TTL before changes**, raise it after stabilization
- Negative caching (NXDOMAIN) uses the SOA MINIMUM TTL
- Cache poisoning is mitigated by DNSSEC, port/ID randomization
- CDNs use low TTLs (60-300s) for dynamic traffic routing
