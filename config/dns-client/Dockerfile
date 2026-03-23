FROM alpine:latest

# Install comprehensive DNS tools
RUN apk add --no-cache \
    bind-tools \
    drill \
    curl \
    wget \
    openssl \
    tcpdump \
    net-tools \
    iputils \
    bash \
    jq \
    python3 \
    py3-pip \
    whois \
    nmap \
    vim \
    less \
    tree

# Create lab user
RUN adduser -D -s /bin/bash labuser

# Set bash as default shell
SHELL ["/bin/bash", "-c"]

# Welcome message
RUN echo '#!/bin/bash' > /etc/profile.d/welcome.sh && \
    echo 'echo ""' >> /etc/profile.d/welcome.sh && \
    echo 'echo "╔══════════════════════════════════════════════════════════════╗"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║              🌐 DNS Learning Lab - Client Shell             ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "╠══════════════════════════════════════════════════════════════╣"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║  Tools: dig, nslookup, host, drill, curl, whois, nmap      ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║  Labs:  /labs/                                              ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║  Scripts: /scripts/                                         ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║                                                              ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║  DNS Servers:                                                ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║    BIND Primary:    172.25.0.10 (ns1.lab.dns)               ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║    BIND Secondary:  172.25.0.11 (ns2.lab.dns)               ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║    Unbound:         172.25.0.20 (resolver.lab.dns)          ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "║    CoreDNS:         172.25.0.30 (coredns.lab.dns)           ║"' >> /etc/profile.d/welcome.sh && \
    echo 'echo "╚══════════════════════════════════════════════════════════════╝"' >> /etc/profile.d/welcome.sh && \
    echo 'echo ""' >> /etc/profile.d/welcome.sh && \
    chmod +x /etc/profile.d/welcome.sh

WORKDIR /labs

CMD ["/bin/bash", "-l"]
