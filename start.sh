#!/bin/bash
set -e

echo "1) Building and starting Open5GS + UERANSIM..."
docker compose -f docker-compose.yml -f docker-compose.user-plane.yml up -d --build

echo "2) Waiting for MongoDB and core services..."
sleep 15

if [ -f scripts/subscriber.sh ]; then
  echo "3) Adding default test subscriber..."
  bash scripts/subscriber.sh add || true
fi

echo "4) Restarting UE to register with the core..."
docker compose -f docker-compose.yml -f docker-compose.user-plane.yml restart ue

echo "Done! Check status with:"
echo "  docker compose -f docker-compose.yml -f docker-compose.user-plane.yml ps"
echo "Test 5G internet with:"
echo "  docker exec -it ue ping -I uesimtun0 -c 4 8.8.8.8"
