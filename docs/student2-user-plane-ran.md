# Student 2 — User Plane (UPF) and RAN (UERANSIM)

This part implements the Open5GS User Plane Function (`upf/`) and the UERANSIM
5G gNodeB/UE simulator (`ueransim/`), plus a Docker Compose override file so the
full end-to-end 5G Standalone (SA) stack can be launched without modifying
Student 3's `docker-compose.yml`.

## Files

| File | Purpose |
|---|---|
| `upf/Dockerfile` | Builds `open5gs-upf:latest` from `ppa:open5gs/latest` on Ubuntu 22.04 |
| `upf/configs/upf.yaml` | UPF PFCP (`10.45.0.20`), GTP-U (`10.45.0.20`), UE pool (`10.46.0.0/16` on `ogstun`), DNN `internet` |
| `upf/entrypoint.sh` | Creates `ogstun`, assigns `10.46.0.1/16`, enables IPv4 forwarding, adds idempotent NAT masquerade |
| `ueransim/Dockerfile` | Multi-stage build of UERANSIM `v3.2.6` (`nr-gnb`, `nr-ue`, `nr-cli`, `libdevbnd.so`) |
| `ueransim/configs/gnb.yaml` | gNB config connecting to AMF at `10.45.0.11:38412` (PLMN `999/70`, TAC `1`, SST `1`) |
| `ueransim/configs/ue.yaml` | UE config matching `scripts/subscriber.sh` defaults (`imsi-999700000000001`, SST `1`, DNN `internet`) |
| `docker-compose.user-plane.yml` | Compose override adding `upf`, `gnb`, and `ue` to the `open5gs` network |

## Network and IP allocation

Follows the Control Plane Handoff Guide (`10.45.0.0/16` subnet, UE pool `10.46.0.0/16`):

| Service | Static IP | Interface / Port | Role |
|---|---|---|---|
| `upf` | `10.45.0.20` | PFCP `8805/UDP`, GTP-U `2152/UDP`, Metrics `9090/TCP` | User Plane Function (`ogstun` gateway `10.46.0.1/16`) |
| `gnb` | `10.45.0.30` | NGAP `38412/SCTP` → AMF `10.45.0.11`, GTP-U `2152/UDP` | UERANSIM gNodeB |
| `ue` | `10.45.0.31` | Radio link → gNB `10.45.0.30`, `uesimtun0` (`10.46.0.x`) | UERANSIM UE |

## Standalone image builds

```bash
docker build -t open5gs-upf:latest ./upf
docker build -t open5gs-ueransim:latest ./ueransim
```

## Integration with Docker Compose

Run alongside Student 3's `docker-compose.yml`:

```bash
docker compose -f docker-compose.yml -f docker-compose.user-plane.yml up -d --build
bash scripts/subscriber.sh add
```

If `ue` started before the subscriber was provisioned in MongoDB, restart it:

```bash
docker compose -f docker-compose.yml -f docker-compose.user-plane.yml restart ue
```

## Verification commands

```bash
# 1. PFCP association between SMF and UPF
docker logs smf 2>&1 | grep -i pfcp
docker logs upf 2>&1 | grep -i pfcp

# 2. NG Setup between gNB and AMF
docker logs gnb 2>&1 | grep -i "NG Setup"
docker logs amf 2>&1 | grep -i "gNB-N2"

# 3. UE registration and PDU session tunnel
docker logs ue 2>&1 | grep -E "Registration is successful|TUN interface"

# 4. End-to-end user-plane connectivity
docker exec ue ping -I uesimtun0 -c 4 8.8.8.8
```

## Control-plane note

In the current `control-plane` branch, `control-plane/configs/amf.yaml` and
`control-plane/configs/smf.yaml` have a 1-space YAML indentation mismatch
(`timer:` is indented one space more than `count:`), which prevents `amf` and
`smf` from parsing their configs on startup. That must be fixed on the
`control-plane` branch before running the full end-to-end integration test.
