FROM ubuntu:22.04 AS builder

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    git \
    libsctp-dev \
    lksctp-tools \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git clone --depth 1 --branch v3.2.6 https://github.com/aligungr/UERANSIM.git . \
    && make -j"$(nproc)"

FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    libsctp1 \
    lksctp-tools \
    iproute2 \
    iputils-ping \
    curl \
    net-tools \
    dnsutils \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /src/build/nr-gnb /usr/local/bin/nr-gnb
COPY --from=builder /src/build/nr-ue /usr/local/bin/nr-ue
COPY --from=builder /src/build/nr-cli /usr/local/bin/nr-cli
COPY --from=builder /src/build/libdevbnd.so /usr/local/lib/libdevbnd.so
RUN ldconfig

WORKDIR /etc/ueransim

COPY configs/gnb.yaml /etc/ueransim/gnb.yaml
COPY configs/ue.yaml /etc/ueransim/ue.yaml
