[200~cat << 'EOF' > README.md
# Open5GS Containerized 5G Core (Docker + Docker Compose)

## Team Roles
- *Student 1 (control-plane):* Base Dockerfile, NRF, AMF, AUSF, UDM, UDR, PCF, NSSF, BSF
- *Student 2 (user-plane-ran):* UPF entrypoint script, SMF/UPF configs, UERANSIM
- *Student 3 (compose-webui):* docker-compose.yml, MongoDB, WebUI, scaling & Wireshark traces

## Static Docker Network Plan (10.45.0.0/16)
| Service | Static IP | Role |
| :--- | :--- | :--- |
| mongodb | 10.45.0.5 | Subscriber database |
| webui | 10.45.0.6 | Open5GS WebUI (:9999) |
| nrf | 10.45.0.10 | NF Repository Function |
| amf | 10.45.0.11 | Access & Mobility Management |
| smf | 10.45.0.12 | Session Management |
| upf | 10.45.0.20 | User Plane Function |
| ausf | 10.45.0.13 | Authentication Server |
| udm | 10.45.0.14 | Unified Data Management |
| udr | 10.45.0.15 | Unified Data Repository |
| pcf | 10.45.0.16 | Policy Control Function |
| nssf | 10.45.0.17 | Network Slice Selection |
| bsf | 10.45.0.18 | Binding Support Function |
| gnb | 10.45.0.30 | UERANSIM gNodeB |
| ue | 10.45.0.31 | UERANSIM UE |
## Quick Start & Stop

### Start (from a fresh machine)
```bash
chmod +x start.sh stop.sh
./start.sh
