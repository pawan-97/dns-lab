# Lab 16: Split Horizon / Private DNS

## 🎯 Objective
Understand split-horizon DNS (internal vs external resolution), VPC DNS, and hybrid DNS architectures.

---

## 📖 Theory

### Split-Horizon DNS
Same domain name → different answers depending on who's asking.

```
┌─────────────────────────────────────────────────────────┐
│                  Split-Horizon DNS                        │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  External User queries: api.company.com                   │
│    → DNS returns: 203.0.113.50 (public IP / load balancer)│
│                                                           │
│  Internal User queries: api.company.com                   │
│    → DNS returns: 10.0.1.50 (private IP / direct)         │
│                                                           │
│  Same domain name. Different answer. Based on source.     │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

### Cloud VPC DNS
| Cloud | Service | Features |
|-------|---------|----------|
| **AWS** | Route 53 Private Hosted Zones | VPC-only DNS, VPC association |
| **GCP** | Cloud DNS Private Zones | VPC-scoped, DNS forwarding |
| **Azure** | Private DNS Zones | VNet links, auto-registration |

### Hybrid DNS (On-Prem + Cloud)
```
┌──────────────────┐         ┌──────────────────┐
│  On-Premises     │         │  Cloud (AWS/GCP)  │
│  ┌────────────┐  │  VPN/   │  ┌────────────┐  │
│  │ Internal   │◀─┤─DX/IC──▶│  │ Cloud DNS  │  │
│  │ DNS Server │  │         │  │ (Private)  │  │
│  └────────────┘  │         │  └────────────┘  │
│                  │         │                  │
│  corp.internal   │         │  vpc.internal     │
│  resolves locally│         │  resolves in VPC  │
└──────────────────┘         └──────────────────┘

DNS Forwarding:
  On-prem forwards *.vpc.internal → Cloud DNS
  Cloud forwards *.corp.internal → On-prem DNS
```

---

## 🧪 Hands-On Exercises

### Exercise 16.1: Internal Zone Queries
```bash
docker exec -it dns-client bash -l

# Query internal zone records (only visible on internal network)
dig @172.25.0.10 db.internal.lab.dns A +short
dig @172.25.0.10 redis.internal.lab.dns A +short
dig @172.25.0.10 rabbitmq.internal.lab.dns A +short
dig @172.25.0.10 elasticsearch.internal.lab.dns A +short

# Compare with public zone
dig @172.25.0.10 www.lab.dns A +short

# Internal services have different IPs (172.26.x.x)
# Public services have 172.25.x.x IPs
```

### Exercise 16.2: Compare Internal vs External
```bash
# "External" zone
echo "=== Public Records (lab.dns) ==="
dig @172.25.0.10 www.lab.dns A +short
dig @172.25.0.10 api.lab.dns CNAME +short

# "Internal" zone
echo ""
echo "=== Internal Records (internal.lab.dns) ==="
dig @172.25.0.10 api.internal.lab.dns A +short
dig @172.25.0.10 db.internal.lab.dns A +short
dig @172.25.0.10 grafana.internal.lab.dns A +short
dig @172.25.0.10 prometheus.internal.lab.dns A +short

# Notice: same service name (api), different IPs based on zone
```

### Exercise 16.3: Internal Zone TXT Marker
```bash
# Internal zone has a marker TXT record
dig @172.25.0.10 internal.lab.dns TXT +short
# "internal-zone-marker: this should not be visible externally"

# In production: internal zones would be filtered by source IP
# Our lab simulates this with separate zones
```

### Exercise 16.4: Resolver Forwarding (Split Resolution)
```bash
# Unbound forwards lab.dns to BIND
dig @172.25.0.20 www.lab.dns A +short  # → BIND

# Unbound forwards internal.lab.dns to BIND
dig @172.25.0.20 db.internal.lab.dns A +short  # → BIND

# Unbound forwards everything else to public DNS
dig @172.25.0.20 www.google.com A +short  # → 8.8.8.8

# This is the split-horizon forwarding pattern!
# Internal: lab.dns, internal.lab.dns → BIND
# External: everything else → public DNS
```

### Exercise 16.5: Private DNS Service Discovery
```bash
# Internal services map - like a mini service discovery
echo "Internal Services:"
for svc in db redis rabbitmq elasticsearch vault jenkins api admin grafana prometheus; do
    IP=$(dig @172.25.0.10 $svc.internal.lab.dns A +short 2>/dev/null)
    if [ -n "$IP" ]; then
        echo "  $svc.internal.lab.dns → $IP"
    fi
done
```

---

## 📝 Key Takeaways
- Split-horizon: same name, different answers based on requester
- Cloud VPCs have built-in private DNS (Route 53, Cloud DNS)
- Hybrid DNS uses forwarding rules between on-prem and cloud
- Internal zones should NEVER leak to external networks
- Resolver forwarding rules implement split-horizon at the resolver level
