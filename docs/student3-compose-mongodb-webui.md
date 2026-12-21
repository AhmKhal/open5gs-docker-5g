# Student 3 — Docker Compose, MongoDB and WebUI

This part ties the Open5GS 5G core together: one Docker network with static
IPs, the MongoDB subscriber database, the Open5GS WebUI, subscriber
provisioning, and packet captures for Wireshark.

Open5GS version: **v2.8.0** (the version Ahmed's control-plane image installs;
the WebUI is built from the same release).

## Files

| File | Purpose |
|---|---|
| `docker-compose.yml` | Network, static IPs, MongoDB, WebUI, the 9 control-plane NFs, optional capture service |
| `webui/Dockerfile` | Builds the Open5GS WebUI (Node.js) from the v2.8.0 source |
| `webui/create-admin.js` | Creates the default WebUI login `admin` / `1423` on first start |
| `scripts/subscriber.sh` | Add, list, show and remove subscribers in MongoDB |
| `captures/` | Where `.pcap` files are written (`*.pcap` is gitignored) |

Not part of this work and not modified: `control-plane/` (Ahmed),
`upf/` and `ueransim/` (Student 2).

## Network and IP allocation

Docker bridge network `open5gs`, subnet `10.45.0.0/16`, gateway `10.45.0.1`,
Linux bridge name `br-open5gs`. The addresses follow Ahmed's Control Plane
handoff, i.e. the addresses in `control-plane/configs/*.yaml`. (The older
table in `README.md` does not match these and is not used.)

| Service | IP | Port(s) | Owner |
|---|---|---|---|
| mongodb | 10.45.0.5 | 27017 | Student 3 |
| webui | 10.45.0.6 | 9999 | Student 3 |
| nrf | 10.45.0.10 | 7777 (SBI) | Ahmed |
| amf | 10.45.0.11 | 7777, 38412/SCTP (NGAP) | Ahmed |
| smf | 10.45.0.12 | 7777, 8805/UDP (PFCP) | Ahmed |
| ausf | 10.45.0.13 | 7777 | Ahmed |
| udm | 10.45.0.14 | 7777 | Ahmed |
| udr | 10.45.0.15 | 7777 | Ahmed |
| pcf | 10.45.0.16 | 7777 | Ahmed |
| nssf | 10.45.0.17 | 7777 | Ahmed |
| bsf | 10.45.0.18 | 7777 | Ahmed |
| upf | 10.45.0.20 | 8805, 2152/UDP | Student 2 (expected by `smf.yaml`) |

The WebUI address 10.45.0.6 was chosen for this part (next to MongoDB); it is
not referenced by any other configuration.

Ports published to the host: `9999` (WebUI) and `127.0.0.1:27017` (MongoDB,
local machine only, for debugging).

## Prerequisites

- Docker Desktop (tested with Docker 29.10.2, Compose v5.8.1).
- Open a **new** terminal after installing Docker Desktop. A terminal opened
  before the install cannot find `docker-credential-desktop`, and
  `docker compose build` fails with
  `error getting credentials ... executable file not found in %PATH%`
  (see Troubleshooting).

## Quick start

```bash
docker compose up -d --build         # build images and start everything
docker compose ps                    # status
bash scripts/subscriber.sh add       # add the default test subscriber
```

Open <http://localhost:9999> and log in with **admin / 1423**.

Start-up order is handled by Compose: MongoDB must be *healthy* before the
WebUI, UDR and PCF start; every NF except NRF starts after NRF.

Stop:

```bash
docker compose down        # removes containers and network, KEEPS the database
docker compose down -v     # also deletes the database volume (all subscribers)
```

## MongoDB

- Image `mongo:6.0`, database `open5gs`.
- Data lives in the named volume `open5gs-mongo-data`, so subscribers and the
  WebUI account survive `docker compose down` / `up`.
- Healthcheck: `mongosh` ping every 5 s.
- Used by: WebUI (read/write), UDR and PCF (read), all via
  `mongodb://10.45.0.5/open5gs`.

Open a shell on the database:

```bash
docker exec -it mongodb mongosh open5gs
```

## WebUI

- Built from the Open5GS v2.8.0 source (`webui/` folder), production mode.
- Default login `admin` / `1423`. Upstream creates this account only in
  development mode, so `create-admin.js` creates it at container start
  **only if no account exists**; existing accounts are never changed.
  Change the password in the WebUI after the first login.
- Healthcheck: HTTP request to port 9999 every 10 s
  (`docker compose ps` shows `healthy`).
- Subscribers can be added in the WebUI (*Subscriber* → *+*) or with the
  script below; both write the same MongoDB collection.

## Subscribers (`scripts/subscriber.sh`)

Runs `mongosh` inside the `mongodb` container, so no local MongoDB tools are
needed. On Windows, run it from Git Bash.

```bash
bash scripts/subscriber.sh add                         # default test subscriber
bash scripts/subscriber.sh add 999700000000005         # other IMSI, default keys
bash scripts/subscriber.sh add IMSI K OPC              # custom keys
bash scripts/subscriber.sh add-range 999700000000001 50  # 50 consecutive IMSIs
bash scripts/subscriber.sh list
bash scripts/subscriber.sh show 999700000000001
bash scripts/subscriber.sh remove 999700000000001
bash scripts/subscriber.sh count
```

Defaults (match the UERANSIM sample UE and the PLMN in Ahmed's configs):

| Field | Value |
|---|---|
| IMSI | 999700000000001 (MCC 999, MNC 70) |
| K | 465B5CE8B199B49FAA5F0A2EE238A6BC |
| OPc | E8ED289DEBA952E4283B54E88E6183CA |
| AMF | 8000 |
| Slice / DNN | SST 1 / `internet` |

- The document format is the one used by upstream `open5gs-dbctl` (v2.8.0).
- Adding an IMSI that already exists does nothing (safe to re-run).
- IMSI, K and OPc are validated (15 digits / 32 hex characters) before
  anything is sent to the database.

**For Student 2:** the UERANSIM UE config must use the same IMSI
(`supi: imsi-999700000000001`), `key`, `op` with `opType: OPC`, `amf: 8000`,
MCC 999 / MNC 70, slice SST 1 and DNN `internet`. For several UEs
(`nr-ue -n N`), add the same number of consecutive IMSIs with `add-range`.

## Scaling

- **Subscribers / UEs:** `add-range FIRST_IMSI COUNT` provisions up to 1000
  subscribers in one call, matching UERANSIM's consecutive IMSIs for
  `nr-ue -n COUNT`.
- **NF replicas:** `docker compose up --scale` cannot be used for the core
  NFs: each has a fixed `container_name` and static IP that other configs
  point to. A second instance of an NF needs its own service entry, its own
  IP and its own config file (it registers with NRF like the first one).

## Packet captures (Wireshark)

The optional `capture` service runs `tcpdump` on the `br-open5gs` bridge, so
it records traffic between **all** containers in one file. It is off unless
the `capture` profile is used.

```bash
docker compose --profile capture up -d capture   # start recording
# ... run the scenario ...
docker compose stop capture                      # stop; file is complete
ls captures/                                     # open5gs-YYYYMMDD-HHMMSS.pcap
```

Open the file in Wireshark. Open5GS uses plain HTTP/2 without TLS on port
7777, and Wireshark does not decode it automatically: use
*Analyze → Decode As…* and set TCP port **7777 → HTTP2** (and TCP port
**27017 → MONGO** for database traffic).

Useful display filters:

| Filter | Shows |
|---|---|
| `http2.headers.path contains "nnrf"` | NF registration / heartbeats / discovery with NRF |
| `http2.headers.path contains "nudr"` | UDM/PCF reading subscriber data from UDR |
| `http2.headers.path contains "nausf"` / `"nudm"` | Authentication (needs AMF) |
| `ngap` | gNB ↔ AMF (needs AMF and gNB) |
| `nas-5gs` | UE registration / PDU session (needs AMF) |
| `pfcp` | SMF ↔ UPF (needs SMF and UPF) |
| `gtp` | User-plane traffic (needs UPF) |
| `mongo` | Database queries (with the Decode As above) |

Tested: a 10-minute capture with AMF/SMF down contained HTTP/2 heartbeats
from all six running NFs to NRF and MongoDB traffic from the WebUI, UDR and
PCF.

## Verification commands

All of these were run successfully with AMF and SMF down:

```bash
# 1. Containers and IPs
docker compose ps
docker network inspect open5gs --format '{{range .Containers}}{{.Name}} {{.IPv4Address}}{{println}}{{end}}'

# 2. NFs registered with NRF (expect NRF, NSSF, AUSF, UDM, BSF, PCF, UDR)
docker exec nssf curl -s --http2-prior-knowledge http://10.45.0.10:7777/nnrf-nfm/v1/nf-instances

# 3. UDR serves a subscriber from MongoDB (what UDM requests during registration)
docker exec nssf curl -s --http2-prior-knowledge \
  http://10.45.0.15:7777/nudr-dr/v1/subscription-data/imsi-999700000000001/authentication-data/authentication-subscription

# 4. UDR and PCF connected to MongoDB
docker logs udr 2>&1 | grep "MongoDB URI"
docker logs pcf 2>&1 | grep "MongoDB URI"
```

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `docker compose build`: `docker-credential-desktop ... not found in %PATH%` | Terminal opened before Docker Desktop was installed. Restart VS Code / the terminal. Do not remove `credsStore` from `~/.docker/config.json`. |
| `amf` / `smf` keep restarting, log says `Failed to parse configuration file` | YAML indentation error in `control-plane/configs/amf.yaml` (line 52) and `smf.yaml` (line 40): `timer:` is indented one space more than `count:`. To be fixed in the control-plane configs. |
| WebUI login fails | Check the account exists: `docker exec mongodb mongosh --quiet open5gs --eval "db.accounts.find({}, {username:1})"`. It is created at WebUI start when no account exists. |
| SMF logs PFCP association failures | Expected until the UPF (10.45.0.20) is added. |
| Port 9999 already in use | Change the left side of `"9999:9999"` in `docker-compose.yml`. |

## Status

Done and tested: network and static IPs, MongoDB with persistent storage and
healthcheck, WebUI build and login, subscriber provisioning (script and WebUI),
UDR/PCF database access, NF registration with NRF for the seven NFs that
start, packet capture.

Waiting on others:
- **AMF and SMF** do not start until the YAML indentation is fixed in
  `control-plane/configs/amf.yaml` and `smf.yaml`.
- **UPF, gNB, UE** services are added to `docker-compose.yml` once Student 2's
  images and configs are ready. Then: UE registration, PDU session, `ping`
  through the tunnel, and the matching Wireshark traces.
