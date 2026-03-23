# Lab 05: DNS Resolution Internals

## 🎯 Objective
Deep-dive into how DNS resolution works internally — from stub resolvers to root servers, including negative caching.

---

## 📖 Theory

### The Resolution Chain
```
┌─────────────────────────────────────────────────────────────────────────┐
│                     DNS Resolution Deep Dive                             │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  Application (Browser/curl)                                              │
│       │                                                                  │
│       ▼                                                                  │
│  ┌─────────────┐                                                         │
│  │ Stub Resolver│  OS-level resolver (/etc/resolv.conf)                  │
│  │ (libc/musl) │  - Checks /etc/hosts                                   │
│  └──────┬──────┘  - Checks nsswitch.conf                                │
│         │         - Sends query to configured nameserver                 │
│         ▼                                                                │
│  ┌──────────────┐                                                        │
│  │  Recursive   │  Your ISP/Corporate DNS or 8.8.8.8/1.1.1.1           │
│  │  Resolver    │  - Checks its cache first                             │
│  │  (Unbound)   │  - If miss: iterative resolution begins               │
│  └──────┬───────┘                                                        │
│         │                                                                │
│         ├──────────▶ Root Servers (13 clusters, 1000+ anycast)          │
│         │            "I don't know lab.dns, try .dns TLD"               │
│         │                                                                │
│         ├──────────▶ TLD Servers (.dns)                                 │
│         │            "Try ns1.lab.dns at 172.25.0.10"                   │
│         │                                                                │
│         └──────────▶ Authoritative Server (BIND)                        │
│                      "www.lab.dns = 172.25.0.50"                        │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

### Root Servers
There are **13 logical root server clusters** (a.root-servers.net through m.root-servers.net), served by **1000+ physical servers** worldwide using **Anycast routing**.

### Negative Caching
When a query results in NXDOMAIN (name doesn't exist), the resolver **caches the negative result** for the duration of the SOA MINIMUM TTL. This prevents repeated queries for non-existent names.

---

## 🧪 Hands-On Exercises

### Exercise 5.1: Examine the Stub Resolver
```bash
docker exec -it dns-client bash -l

# Check resolver configuration
cat /etc/resolv.conf
# nameserver 172.25.0.20  ← points to our Unbound resolver

# Check name resolution order
cat /etc/nsswitch.conf 2>/dev/null || echo "Not present (Alpine uses musl)"

# Check /etc/hosts (stub resolver checks this first!)
cat /etc/hosts

# Verify that the stub resolver uses our configured nameserver
dig www.lab.dns +short
# This went: stub → Unbound (172.25.0.20) → BIND (172.25.0.10)
```

### Exercise 5.2: Authoritative Query vs Recursive Query
```bash
# ── Direct authoritative query (no recursion) ──
dig @172.25.0.10 www.lab.dns A +norecurse +comments
# Flags: "aa" present → authoritative answer
# BIND doesn't offer recursion (it's auth-only)

# ── Recursive query via resolver ──
dig @172.25.0.20 www.lab.dns A +recurse +comments
# Flags: "ra" present → recursion available
# Unbound recursed to BIND to get the answer
```

### Exercise 5.3: Root Servers
```bash
# List all 13 root servers
dig . NS +short

# Query a root server directly (you'll get a referral, not an answer)
dig @198.41.0.4 www.google.com A +norecurse
# You get AUTHORITY section pointing to .com TLD servers

# See root hints file (used by resolvers to find root servers)
# Root servers are hardcoded in every recursive resolver
```

### Exercise 5.4: Trace Full Resolution Path
```bash
# Trace the complete resolution path
dig www.google.com +trace +additional

# Step-by-step breakdown:
# 1. Query root (.) → referred to .com TLD
# 2. Query .com TLD → referred to google.com NS
# 3. Query google.com NS → final answer

# Now trace our lab domain
dig @172.25.0.20 www.lab.dns +trace
```

### Exercise 5.5: Negative Caching (NXDOMAIN)
```bash
# Query a non-existent domain
dig @172.25.0.10 nonexistent.lab.dns A

# Notice:
# - Status: NXDOMAIN
# - AUTHORITY section has SOA record
# - The MINIMUM field in SOA = negative cache TTL

# Query via resolver (will cache the NXDOMAIN)
dig @172.25.0.20 nonexistent.lab.dns A

# Query again - notice it's cached
dig @172.25.0.20 nonexistent.lab.dns A
# TTL on SOA in AUTHORITY section is counting down
```

### Exercise 5.6: Query Timing Analysis
```bash
# Measure query time - first query (cold cache)
dig @172.25.0.20 www.example.com A +stats 2>&1 | grep "Query time"

# Second query (warm cache) - should be much faster
dig @172.25.0.20 www.example.com A +stats 2>&1 | grep "Query time"

# Compare authoritative vs recursive timing
dig @172.25.0.10 www.lab.dns A +stats 2>&1 | grep "Query time"  # Auth
dig @172.25.0.20 www.lab.dns A +stats 2>&1 | grep "Query time"  # Recursive
```

### Exercise 5.7: EDNS (Extension Mechanisms for DNS)
```bash
# See EDNS information in queries
dig @172.25.0.10 www.lab.dns A +edns=0

# Check EDNS buffer size
dig @172.25.0.10 www.lab.dns A +bufsize=4096

# EDNS allows:
# - Larger UDP packets (>512 bytes)
# - DNSSEC (DO flag)
# - Client Subnet (ECS)
# - Cookies (for DDoS protection)
```

---

## 📝 Key Takeaways
- Stub resolver is in the OS (`/etc/resolv.conf`) — it just forwards queries
- Recursive resolvers do the heavy lifting: Root → TLD → Authoritative
- 13 root server clusters (1000+ physical servers) serve the root zone
- Negative caching prevents repeated lookups for non-existent names
- EDNS extends DNS beyond the original 512-byte UDP limit
