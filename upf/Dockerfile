FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    software-properties-common \
    curl \
    gnupg \
    ca-certificates \
    iproute2 \
    iputils-ping \
    net-tools \
    iptables \
    && add-apt-repository ppa:open5gs/latest \
    && apt-get update \
    && apt-get install -y \
    open5gs-upf \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /etc/open5gs

COPY configs/upf.yaml /etc/open5gs/upf.yaml
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["open5gs-upfd", "-c", "/etc/open5gs/upf.yaml"]
