# Lab 11: DNS Load Balancing & Traffic Routing

## 🎯 Objective
Learn round-robin DNS, GeoDNS, latency-based, failover, and weighted routing.

---

## 📖 Theory

### DNS Load Balancing Methods
```
┌───────────────────────────────────────────────────────────────┐
│              DNS Traffic Routing Methods                       │
├───────────────────────────────────────────────────────────────┤
│                                                                │
│  🔄 Round-Robin      Multiple A records, rotated each query   │
│  🌍 GeoDNS           Return nearest server by client location │
│  ⚡ Latency-Based    Return server with lowest latency        │
│  🛡️ Failover         Switch to backup on primary failure      │
│  ⚖️ Weighted         Distribute by percentage (80/20 split)   │
│                                                                │
│  AWS Route53 supports ALL of these!                           │
│                                                                │
└───────────────────────────────────────────────────────────────┘
```

### Round-Robin DNS
```
Query 1: app.lab.dns → 172.25.0.50, 172.25.0.51  (order 1)
Query 2: app.lab.dns → 172.25.0.51, 172.25.0.50  (order 2)
Query 3: app.lab.dns → 172.25.0.50, 172.25.0.51  (order 3)

Client typically uses first IP → load is distributed
```

### Limitations of DNS Load Balancing
| Issue | Description |
|-------|-------------|
| **No health checks** | DNS doesn't know if server is down |
| **Caching** | Clients cache responses for TTL duration |
| **Uneven distribution** | NAT/proxy means one IP serves many clients |
| **Sticky sessions** | DNS rotation doesn't ensure session affinity |

---

## 🧪 Hands-On Exercises

### Exercise 11.1: Round-Robin DNS
```bash
docker exec -it dns-client bash -l

# app.lab.dns has TWO A records (round-robin)
dig @172.25.0.10 app.lab.dns A +noall +answer

# Query multiple times - observe order rotation
for i in $(seq 1 10); do
    echo "Query $i: $(dig @172.25.0.10 app.lab.dns A +short | tr '\n' ' ')"
done

# Verify both servers are reachable
curl -s http://172.25.0.50/hostname
curl -s http://172.25.0.51/hostname
```

### Exercise 11.2: Simulate Load Balancing
```bash
# Use the round-robin DNS to "load balance" requests
for i in $(seq 1 20); do
    # Resolve and connect to first returned IP
    IP=$(dig @172.25.0.10 app.lab.dns A +short | head -1)
    HOSTNAME=$(curl -s http://$IP/hostname 2>/dev/null)
    echo "Request $i → IP: $IP → Server: $HOSTNAME"
done

# You should see requests distributed between webserver1 and webserver2
```

### Exercise 11.3: Multiple MX Records (Email Load Balancing)
```bash
# MX records use priority for load distribution
dig @172.25.0.10 mail-lab.dns MX +noall +answer

# Priority order:
# 10 = primary (most traffic)
# 20 = secondary (failover)
# 50 = backup (last resort)

# This is email's built-in failover mechanism
```

### Exercise 11.4: SRV Record Weighted Load Balancing
```bash
# SRV records have priority AND weight fields
dig @172.25.0.10 _http._tcp.lab.dns SRV +noall +answer

# SRV weight distribution:
# Same priority: distribute by weight (higher weight = more traffic)
# Different priority: lower priority number = preferred

# Example: weight 60 vs weight 40 → 60% vs 40% distribution
```

### Exercise 11.5: TTL Impact on Load Balancing
```bash
# Low TTL enables more frequent re-resolution
dig @172.25.0.10 fast.lab.dns A +noall +answer  # 60s TTL
dig @172.25.0.10 slow.lab.dns A +noall +answer  # 86400s TTL

# For effective DNS load balancing, keep TTLs LOW (60-300s)
# High TTLs mean clients stick to one IP for a long time

# Real CDNs use very low TTLs:
dig www.cloudflare.com A +noall +answer  # Check TTL
dig www.google.com A +noall +answer      # Check TTL
```

### Exercise 11.6: Health-Aware DNS (Concept)
```bash
# Standard DNS has NO health checks
# Managed DNS (Route53, Cloudflare) adds health checks

# To simulate: check if both servers are healthy
echo "Webserver 1:"
curl -s http://172.25.0.50/health | jq .
echo "Webserver 2:"
curl -s http://172.25.0.51/health | jq .

# In production, Route53/Cloudflare would:
# 1. Health-check each endpoint every 30s
# 2. Remove unhealthy endpoints from DNS responses
# 3. Return only healthy IPs to clients
```

---

## 📝 Key Takeaways
- **Round-robin**: Simplest form — multiple A records, rotated
- **GeoDNS**: Returns closest server (Cloudflare, Route53)
- **Failover**: Requires health checks (managed DNS only)
- **Weighted**: Percentage-based distribution
- DNS load balancing has limitations: no health awareness, caching effects
- Keep TTLs low (60-300s) for effective DNS-based load balancing
