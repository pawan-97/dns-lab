# Lab 03: DNS Basics (Core Concepts)

## 🎯 Objective
Understand how DNS works as a distributed system — recursive vs iterative queries, resolvers vs authoritative servers, TTL, and caching.

---

## 📖 Theory

### DNS is a Distributed System
DNS is NOT a single database. It's a **globally distributed**, **hierarchical** database with millions of servers.

### DNS Query Flow
```
    User types "www.lab.dns" in browser
                    │
                    ▼
    ┌──────────────────────────────┐
    │  Stub Resolver (OS/Browser)  │  Step 1: Check local cache
    └──────────────┬───────────────┘
                   │ Cache miss
                   ▼
    ┌──────────────────────────────┐
    │  Recursive Resolver          │  Step 2: Ask recursive resolver
    │  (e.g., 8.8.8.8, Unbound)   │          (ISP DNS, Google, etc.)
    └──────────────┬───────────────┘
                   │ Cache miss - begin resolution
                   ▼
    ┌──────────────────────────────┐
    │  Root Server (.)             │  Step 3: "I don't know, but
    │  (13 logical clusters)       │          ask .dns TLD server"
    └──────────────┬───────────────┘
                   │ Referral
                   ▼
    ┌──────────────────────────────┐
    │  TLD Server (.dns)           │  Step 4: "I don't know, but
    │                              │          ask ns1.lab.dns"
    └──────────────┬───────────────┘
                   │ Referral
                   ▼
    ┌──────────────────────────────┐
    │  Authoritative Server        │  Step 5: "www.lab.dns = 172.25.0.50"
    │  (ns1.lab.dns / BIND)        │          HERE IS YOUR ANSWER!
    └──────────────────────────────┘
```

### Recursive vs Iterative Queries

| Feature | Recursive | Iterative |
|---------|-----------|-----------|
| **Who does the work?** | Resolver does all work | Client follows referrals |
| **Client sends** | One query | Multiple queries |
| **Used by** | End-user stub resolvers | Resolvers talking to authoritative servers |
| **Flag** | `RD` (Recursion Desired) | No `RD` flag |

### Resolver vs Authoritative Server

| | Recursive Resolver | Authoritative Server |
|---|---|---|
| **Role** | Finds answers | Has answers |
| **Data** | Cached from queries | Zone files |
| **Example** | Unbound, Google 8.8.8.8 | BIND, PowerDNS |
| **RD flag** | Accepts RD=1 | Ignores RD flag |
| **AA flag** | Doesn't set AA | Sets AA (Authoritative) |

### TTL (Time To Live)
TTL determines how long a DNS response can be cached:
- **High TTL** (86400 = 24h): Less DNS traffic, slower updates
- **Low TTL** (60 = 1min): More DNS traffic, faster updates

### Forward vs Reverse Lookup
| | Forward | Reverse |
|---|---|---|
| **Query** | Hostname → IP | IP → Hostname |
| **Record** | A / AAAA | PTR |
| **Zone** | `lab.dns` | `0.25.172.in-addr.arpa` |
| **Example** | `www.lab.dns → 172.25.0.50` | `172.25.0.50 → www.lab.dns` |

---

## 🧪 Hands-On Exercises

### Exercise 3.1: Query Types — Recursive vs Authoritative
```bash
docker exec -it dns-client bash -l

# ── Query the AUTHORITATIVE server directly ──
dig @172.25.0.10 www.lab.dns A

# Notice the flags:
# "aa" = Authoritative Answer (this server owns the zone)
# No "ra" flag (recursion is not available - it's auth-only)

# ── Query the RECURSIVE resolver ──
dig @172.25.0.20 www.lab.dns A

# Notice the flags:
# "ra" = Recursion Available
# No "aa" flag (it got the answer by asking the auth server)
```

### Exercise 3.2: Understanding Query Flags
```bash
# Explicitly request recursion
dig @172.25.0.20 www.lab.dns A +recurse

# Disable recursion (iterative mode)
dig @172.25.0.20 www.lab.dns A +norecurse

# See ALL flags in detail
dig @172.25.0.10 lab.dns SOA +comments +stats

# Key flags to spot:
# QR = Query Response (1 = response)
# AA = Authoritative Answer
# RD = Recursion Desired
# RA = Recursion Available
# AD = Authenticated Data (DNSSEC)
```

### Exercise 3.3: Trace the Resolution Path
```bash
# Trace DNS resolution step by step (like following referrals)
dig www.google.com +trace

# This shows:
# 1. Root servers → refer to .com TLD
# 2. .com TLD → refer to google.com NS
# 3. google.com NS → return answer

# Trace our lab domain through the resolver
dig @172.25.0.20 www.lab.dns +trace
```

### Exercise 3.4: TTL and Caching
```bash
# Query and observe TTL countdown
dig @172.25.0.20 www.lab.dns A +noall +answer
# Note the TTL value (e.g., 3600)

# Query again immediately - TTL should be lower!
sleep 5
dig @172.25.0.20 www.lab.dns A +noall +answer
# TTL decreased by ~5 seconds (cached response)

# Compare records with different TTLs
dig @172.25.0.10 fast.lab.dns A +noall +answer  # 60s TTL
dig @172.25.0.10 slow.lab.dns A +noall +answer  # 86400s TTL
```

### Exercise 3.5: Forward vs Reverse Lookups
```bash
# Forward lookup: hostname → IP
dig @172.25.0.10 www.lab.dns A +short
# Returns: 172.25.0.50

# Reverse lookup: IP → hostname
dig @172.25.0.10 -x 172.25.0.50 +short
# Returns: www.lab.dns.

# Forward lookup for mail
dig @172.25.0.10 mail.lab.dns A +short

# Reverse lookup for mail
dig @172.25.0.10 -x 172.25.0.60 +short
```

### Exercise 3.6: Compare dig Output Sections
```bash
# Full query with all sections
dig @172.25.0.10 lab.dns ANY

# Sections explained:
# HEADER - flags, counts
# QUESTION - what was asked
# ANSWER - the response records
# AUTHORITY - NS records for the zone
# ADDITIONAL - extra helpful records (glue)

# Show only specific sections
dig @172.25.0.10 lab.dns NS +noall +authority
dig @172.25.0.10 lab.dns NS +noall +additional
dig @172.25.0.10 lab.dns NS +noall +answer
```

---

## 📝 Key Takeaways
- DNS resolution: Stub Resolver → Recursive Resolver → Root → TLD → Authoritative
- Recursive resolvers **do the work** for clients; authoritative servers **have the data**
- The `AA` flag indicates an authoritative answer; `RA` indicates recursion available
- TTL controls caching duration — balance between performance and freshness
- Forward lookups (A/AAAA) map names to IPs; reverse lookups (PTR) map IPs to names
