#!/bin/bash
set -e

echo "Stopping Open5GS + UERANSIM..."
docker compose -f docker-compose.yml -f docker-compose.user-plane.yml down

echo "Done! All containers are stopped (MongoDB data is preserved)."
