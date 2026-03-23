# Lab 15: DNS Propagation

## 🎯 Objective
Understand what DNS propagation really means (cache expiry, not "spreading"), how TTL affects it, and how to debug stale records.

---

## 📖 Theory

### What Propagation Actually Means
DNS changes don't "propagate" like a wave. **Propagation = old cached records expiring**.

```
┌─────────────────────────────────────────────────────────┐
│            DNS "Propagation" is Cache Expiry              │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  Time 0:  Change A record from 1.1.1.1 → 2.2.2.2        │
│                                                           │
│  Resolver A (cached TTL=300s):                            │
│    0-300s:  Still returns 1.1.1.1 (cached)                │
│    >300s:   Queries auth → gets 2.2.2.2 ✅                │
│                                                           │
│  Resolver B (cached TTL=300s):                            │
│    0-300s:  Still returns 1.1.1.1 (cached)                │
│    >300s:   Queries auth → gets 2.2.2.2 ✅                │
│                                                           │
│  Resolver C (no cache):                                   │
│    0s:      Queries auth → gets 2.2.2.2 ✅ immediately    │
│                                                           │
│  Maximum "propagation" time = previous TTL value          │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

### Migration TTL Strategy
```
Timeline:
─────────────────────────────────────────────────────────
Day -2:   Lower TTL from 86400 → 300
          (Wait 24h for old TTL to expire from all caches)

Day -1:   All resolvers now cache for only 300s

Day 0:    Make DNS change (IP switch)
          Maximum propagation: 300 seconds = 5 minutes!

Day +1:   Verify everything works

Day +7:   Raise TTL back to 86400 (or desired value)
─────────────────────────────────────────────────────────
```

---

## 🧪 Hands-On Exercises

### Exercise 15.1: Observe TTL Countdown (Cache Expiry)
```bash
docker exec -it dns-client bash -l

# Populate resolver cache
dig @172.25.0.20 www.lab.dns A +noall +answer

# Watch TTL decrease
for i in 1 2 3 4 5; do
    echo "--- Query $i ---"
    dig @172.25.0.20 www.lab.dns A +noall +answer
    sleep 5
done
# TTL decreases by ~5 each time → cached response expires when TTL=0
```

### Exercise 15.2: Compare Fast vs Slow TTL
```bash
# Low TTL record (60 seconds)
dig @172.25.0.10 fast.lab.dns A +noall +answer

# High TTL record (86400 seconds = 24 hours)
dig @172.25.0.10 slow.lab.dns A +noall +answer

# If you changed fast.lab.dns:
# Max propagation = 60 seconds

# If you changed slow.lab.dns:  
# Max propagation = 86400 seconds = 24 HOURS
```

### Exercise 15.3: Resolver Differences
```bash
# Different resolvers may have different cached values

echo "=== BIND Primary (authoritative) ==="
dig @172.25.0.10 www.lab.dns A +noall +answer
# Always returns current value (no caching)

echo ""
echo "=== BIND Secondary (authoritative) ==="
dig @172.25.0.11 www.lab.dns A +noall +answer
# Returns transferred zone data

echo ""
echo "=== Unbound (resolver/cache) ==="
dig @172.25.0.20 www.lab.dns A +noall +answer
# May return cached value

echo ""
echo "=== CoreDNS (resolver/cache) ==="
dig @172.25.0.30 www.lab.dns A +noall +answer
# May return cached value
```

### Exercise 15.4: Debugging Stale Records
```bash
# Technique 1: Query authoritative directly (bypass cache)
echo "From authoritative:"
dig @172.25.0.10 www.lab.dns A +short

echo "From resolver (possibly cached):"
dig @172.25.0.20 www.lab.dns A +short

# Technique 2: Check TTL to see if cached
dig @172.25.0.20 www.lab.dns A +noall +answer
# If TTL < zone TTL → its cached

# Technique 3: Use +trace to bypass cache
dig www.lab.dns +trace

# Technique 4: Compare with multiple resolvers
dig @8.8.8.8 example.com A +short 2>/dev/null
dig @1.1.1.1 example.com A +short 2>/dev/null
```

### Exercise 15.5: SOA Serial and Zone Updates
```bash
# SOA serial indicates the zone version
dig @172.25.0.10 lab.dns SOA +short | awk '{print "Primary serial:", $3}'
dig @172.25.0.11 lab.dns SOA +short | awk '{print "Secondary serial:", $3}'

# If serials match → zone transfer is current
# If secondary serial < primary → zone transfer pending
# REFRESH interval determines how often secondary checks

dig @172.25.0.10 lab.dns SOA +multiline | grep -E "serial|refresh|retry|expire"
```

---

## 📝 Key Takeaways
- "DNS propagation" = old cached records expiring (not a broadcast)
- **Maximum propagation time = previous TTL value**
- Lower TTL **before** making changes, wait for old TTL to expire
- Query authoritative servers directly to bypass cache
- Compare SOA serials between primary and secondary
- Different resolvers may show different answers during propagation
