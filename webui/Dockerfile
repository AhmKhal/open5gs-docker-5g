# Open5GS WebUI (subscriber management, port 9999)
#
# The WebUI is not shipped as an apt package: it is the Node.js app in the
# webui/ folder of the Open5GS source tree, so it is built from the release
# tag that matches the Open5GS packages used by the control plane.

ARG OPEN5GS_VERSION=v2.8.0

# ---- build stage: fetch the source and build the Next.js front end ----
FROM node:20-bookworm-slim AS build
ARG OPEN5GS_VERSION

RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch "${OPEN5GS_VERSION}" \
        https://github.com/open5gs/open5gs.git /src

WORKDIR /src/webui
RUN npm clean-install && npm run build

# ---- runtime stage: only the built WebUI, no git / source tree ----
FROM node:20-bookworm-slim
ARG OPEN5GS_VERSION
LABEL org.opencontainers.image.title="open5gs-webui" \
      org.opencontainers.image.version="${OPEN5GS_VERSION}"

WORKDIR /opt/open5gs/webui
COPY --from=build /src/webui ./
COPY create-admin.js ./

# DB_URI is overridden by docker-compose.yml; HOSTNAME must be 0.0.0.0 so the
# server listens on the container's interface, not only on localhost.
# NPM_CONFIG_UPDATE_NOTIFIER=false stops "npm run start" contacting
# registry.npmjs.org on every start (keeps captures clean, works offline).
ENV NODE_ENV=production \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    HOSTNAME=0.0.0.0 \
    PORT=9999 \
    DB_URI=mongodb://mongodb/open5gs

EXPOSE 9999

# create-admin.js adds the default account admin / 1423 if the database has
# no account (upstream only does this in dev mode). "npm run start" then runs
# server/ensure-secret.js (creates SECRET_KEY / JWT_SECRET_KEY in .env) and
# starts the server.
CMD ["sh", "-c", "node create-admin.js && exec npm run start"]
