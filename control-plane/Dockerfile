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
    && add-apt-repository ppa:open5gs/latest \
    && apt-get update \
    && apt-get install -y \
    open5gs-nrf \
    open5gs-amf \
    open5gs-smf \
    open5gs-ausf \
    open5gs-udm \
    open5gs-udr \
    open5gs-pcf \
    open5gs-nssf \
    open5gs-bsf \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /etc/open5gs
