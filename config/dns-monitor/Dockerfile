FROM alpine:latest

RUN apk add --no-cache \
    bind-tools \
    tcpdump \
    bash \
    python3

COPY monitor.sh /usr/local/bin/monitor.sh
RUN chmod +x /usr/local/bin/monitor.sh

CMD ["/usr/local/bin/monitor.sh"]
