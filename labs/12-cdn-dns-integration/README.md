# Lab 12: CDN & DNS Integration

## 🎯 Objective
Understand how CDNs use DNS for content delivery — Anycast, edge caching, CNAME flattening, and Cloudflare proxying.

---

## 📖 Theory

### How CDNs Use DNS
```
┌─────────────────────────────────────────────────────────────┐
│              CDN DNS Resolution Flow                         │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  User in India types: www.example.com                        │
│       │                                                      │
│       ▼                                                      │
│  DNS Resolver resolves → cdn.example.com (CNAME)             │
│       │                                                      │
│       ▼                                                      │
│  CDN Authoritative DNS (GeoDNS / Anycast)                   │
│       │                                                      │
│       ▼                                                      │
│  Returns IP of NEAREST edge server                           │
│  (e.g., Mumbai POP instead of US East)                       │
│       │                                                      │
│       ▼                                                      │
│  ┌──────────────────────────┐                                │
│  │ Edge Server (Mumbai POP) │  Serves cached content         │
│  │ Low latency to user      │  Or fetches from origin        │
│  └──────────────────────────┘                                │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Anycast Routing
- **Unicast**: One IP → one server
- **Anycast**: One IP → MANY servers worldwide
- DNS query goes to the **nearest** server (BGP routing)
- Cloudflare, Google (8.8.8.8), root servers all use Anycast

### CNAME Flattening
Problem: You can't put a CNAME at the zone apex (`example.com`).
Solution: CNAME flattening resolves the CNAME chain and returns the A record directly.

### Cloudflare Proxying
```
DNS Only (gray cloud):    DNS → Your origin server IP
Proxied (orange cloud):   DNS → Cloudflare edge IP → Your origin
```

---

## 🧪 Hands-On Exercises

### Exercise 12.1: CDN CNAME Chains
```bash
docker exec -it dns-client bash -l

# Our lab has CNAME records that mimic CDN behavior
dig @172.25.0.10 cdn.lab.dns CNAME +noall +answer
dig @172.25.0.10 cdn.lab.dns A +noall +answer
# CNAME chain: cdn.lab.dns → www.lab.dns → 172.25.0.50

# Real-world CDN CNAME chains
dig www.github.com CNAME +short
dig www.stackoverflow.com CNAME +short
# You'll see CDN provider domains (Fastly, Cloudflare, etc.)
```

### Exercise 12.2: Anycast DNS
```bash
# Cloudflare uses Anycast - same IP worldwide
dig cloudflare.com A +short
# These IPs are Anycast - routed to nearest Cloudflare POP

# Google's 8.8.8.8 is Anycast
dig @8.8.8.8 o-o.myaddr.l.google.com TXT +short 2>/dev/null
# Shows what Google thinks your source IP is

# Root servers are ALL Anycast
dig . NS +short
# Each a.root-servers.net has many physical locations
```

### Exercise 12.3: CDN DNS Response Analysis
```bash
# Analyze how CDN providers respond
echo "=== Cloudflare ==="
dig www.cloudflare.com A +noall +answer +stats
echo ""

echo "=== GitHub (Fastly CDN) ==="
dig www.github.com A +noall +answer +stats
echo ""

echo "=== Stack Overflow ==="
dig stackoverflow.com A +noall +answer +stats
echo ""

# Notice:
# 1. Low TTLs (for quick edge rotation)
# 2. Multiple A records (redundancy)
# 3. CNAME to CDN domains
```

### Exercise 12.4: Edge Location Detection
```bash
# Cloudflare edge detection
curl -s -o /dev/null -w "%{http_code}" https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || \
    echo "Can't reach Cloudflare from container"

# Different DNS resolvers may return different CDN IPs
dig @8.8.8.8 www.cloudflare.com A +short    # Google's perspective
dig @1.1.1.1 www.cloudflare.com A +short    # Cloudflare's perspective
# May be the same or different depending on your location
```

### Exercise 12.5: CNAME Flattening
```bash
# Zone apex CNAME problem:
# You CANNOT do: lab.dns IN CNAME something.else.com
# Because lab.dns already has NS, SOA records

# CNAME flattening solution (Cloudflare, Route53 ALIAS):
# At zone apex: resolve the CNAME chain → return A record
# Client sees: lab.dns → IP (not the CNAME chain)

# Our lab demonstrates this:
dig @172.25.0.10 lab.dns A +noall +answer      # Zone apex has A record
dig @172.25.0.10 cdn.lab.dns CNAME +noall +answer # Subdomain can have CNAME
```

---

## 📝 Key Takeaways
- CDNs use DNS to route users to the nearest edge server
- **Anycast**: Same IP, multiple physical servers (nearest wins via BGP)
- **CNAME chains**: Domain → CDN CNAME → edge IP
- **CNAME flattening**: Solves the zone-apex CNAME limitation
- Low TTLs allow CDNs to rotate edge servers quickly
- Cloudflare proxying adds DDoS protection and caching at the DNS level
