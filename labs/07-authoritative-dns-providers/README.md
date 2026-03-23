# Lab 07: Authoritative DNS Providers

## 🎯 Objective
Understand managed vs self-hosted authoritative DNS, compare BIND, PowerDNS, and CoreDNS.

---

## 📖 Theory

### Managed vs Self-Hosted DNS

| Feature | Managed DNS | Self-Hosted DNS |
|---------|------------|-----------------|
| **Examples** | Cloudflare, Route53, Google Cloud DNS | BIND, PowerDNS, CoreDNS |
| **Setup** | Minutes | Hours/Days |
| **Maintenance** | Provider handles | You handle |
| **Availability** | 100% SLA | Depends on your infra |
| **Cost** | $/month per zone | Infrastructure cost |
| **Customization** | Limited | Full control |
| **Best for** | Production, enterprise | Learning, custom needs, K8s |

### BIND9 (Berkeley Internet Name Domain)
- **Most widely used** authoritative DNS server
- Written in C, maintained by ISC
- Supports all DNS features (DNSSEC, views, RPZ, etc.)
- Used in this lab as primary and secondary servers

### CoreDNS
- Written in Go, **plugin-based architecture**
- Default DNS server in **Kubernetes**
- Configuration via `Corefile` (much simpler than BIND)
- Extensible with plugins: forward, cache, prometheus, etc.

### PowerDNS
- Database-backed (MySQL, PostgreSQL, SQLite)
- REST API for management
- Separate authoritative and recursive products

---

## 🧪 Hands-On Exercises

### Exercise 7.1: Explore BIND9 Configuration
```bash
docker exec -it dns-client bash -l

# Check BIND9 is running
dig @172.25.0.10 lab.dns SOA +short

# Look at BIND config structure (from host)
# docker exec bind-primary cat /etc/bind/named.conf
# docker exec bind-primary cat /etc/bind/named.conf.options
# docker exec bind-primary cat /etc/bind/named.conf.local

# Check BIND version (we hid it!)
dig @172.25.0.10 version.bind TXT CH +short
```

### Exercise 7.2: Explore CoreDNS
```bash
# CoreDNS serves Kubernetes-style records
dig @172.25.0.30 frontend.production.svc.cluster.local A +short

# CoreDNS Prometheus metrics
curl -s http://172.25.0.30:9153/metrics | head -20

# CoreDNS can also forward to other DNS servers
dig @172.25.0.30 www.lab.dns A +short  # Forwarded to BIND

# Check CoreDNS Corefile (from host)
# docker exec coredns cat /Corefile
```

### Exercise 7.3: Compare BIND vs CoreDNS
```bash
# Same query, different servers
echo "=== BIND ==="
dig @172.25.0.10 www.lab.dns A +noall +answer +stats

echo "=== CoreDNS ==="
dig @172.25.0.30 www.lab.dns A +noall +answer +stats

# Test Kubernetes DNS through CoreDNS
echo "=== Kubernetes Service DNS ==="
dig @172.25.0.30 frontend.production.svc.cluster.local A +short
dig @172.25.0.30 backend-api.production.svc.cluster.local A +short
dig @172.25.0.30 database.production.svc.cluster.local A +short
```

### Exercise 7.4: BIND Zone Management
```bash
# View BIND query logs
docker exec bind-primary cat /var/cache/bind/query.log 2>/dev/null | tail -20

# View BIND named logs
docker exec bind-primary cat /var/cache/bind/named.log 2>/dev/null | tail -20

# Check zone status
docker exec bind-primary rndc status 2>/dev/null || echo "rndc not configured for remote access"
```

### Exercise 7.5: Managed DNS Comparison (Real-World)
```bash
# Check which DNS provider real sites use:

# Cloudflare
dig cloudflare.com NS +short

# AWS Route53
dig amazon.com NS +short
# Look for awsdns- prefix

# Google Cloud DNS
dig google.com NS +short

# Analyze DNS response headers from different providers
dig @ns1.google.com google.com A +comments | head -15
```

---

## 📝 Key Takeaways
- **BIND9**: Most mature, feature-rich, complex configuration
- **CoreDNS**: Modern, plugin-based, Kubernetes default
- **PowerDNS**: Database-backed, API-driven
- Managed DNS (Cloudflare/Route53/GCloud) is best for production
- Self-hosted DNS is essential for learning and custom requirements
