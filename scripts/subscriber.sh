#!/usr/bin/env bash
# Manage Open5GS subscribers in the MongoDB container (Student 3).
#
# Writes the same document format as upstream misc/db/open5gs-dbctl (v2.8.0),
# so subscribers added here appear in the WebUI and are served by the UDR.
#
# Usage:
#   scripts/subscriber.sh add       [IMSI] [K] [OPC]
#   scripts/subscriber.sh add-range FIRST_IMSI COUNT [K] [OPC]
#   scripts/subscriber.sh list
#   scripts/subscriber.sh show      IMSI
#   scripts/subscriber.sh remove    IMSI
#   scripts/subscriber.sh count
#
# Defaults match the UERANSIM sample UE and the PLMN in control-plane/configs
# (MCC 999, MNC 70, slice SST 1, DNN "internet"):
#   IMSI 999700000000001
#   K    465B5CE8B199B49FAA5F0A2EE238A6BC
#   OPC  E8ED289DEBA952E4283B54E88E6183CA
#
# Environment: MONGO_CONTAINER (default: mongodb), DB_NAME (default: open5gs)

set -euo pipefail
export MSYS_NO_PATHCONV=1          # stop Git Bash on Windows rewriting arguments

MONGO_CONTAINER="${MONGO_CONTAINER:-mongodb}"
DB_NAME="${DB_NAME:-open5gs}"

DEFAULT_IMSI="999700000000001"
DEFAULT_K="465B5CE8B199B49FAA5F0A2EE238A6BC"
DEFAULT_OPC="E8ED289DEBA952E4283B54E88E6183CA"
DNN="internet"
SST=1

die()   { echo "error: $*" >&2; exit 1; }
usage() { sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

# Values are checked strictly before being put into the mongosh script.
check_imsi() { [[ "$1" =~ ^[0-9]{15}$ ]]     || die "IMSI must be 15 digits: '$1'"; }
check_hex()  { [[ "$2" =~ ^[0-9A-Fa-f]{32}$ ]] || die "$1 must be 32 hex characters: '$2'"; }

mongo() {
    if ! docker exec "$MONGO_CONTAINER" mongosh --quiet "$DB_NAME" --eval "$1"; then
        [ "$(docker inspect -f '{{.State.Running}}' "$MONGO_CONTAINER" 2>/dev/null)" = "true" ] \
            || die "container '$MONGO_CONTAINER' is not running (start it: docker compose up -d mongodb)"
        return 1
    fi
}

# JavaScript for one subscriber. Upsert on IMSI: an existing subscriber is
# left untouched, so the command is safe to run more than once.
upsert_js() {
    local imsi=$1 k=$2 opc=$3
    cat <<EOF
r = db.subscribers.updateOne({ imsi: "$imsi" }, { \$setOnInsert: {
  schema_version: NumberInt(1),
  imsi: "$imsi",
  msisdn: [], imeisv: [], mme_host: [], mm_realm: [], purge_flag: [],
  slice: [{
    sst: NumberInt($SST),
    default_indicator: true,
    session: [{
      name: "$DNN",
      type: NumberInt(3),
      qos: { index: NumberInt(9),
             arp: { priority_level: NumberInt(8),
                    pre_emption_capability: NumberInt(1),
                    pre_emption_vulnerability: NumberInt(2) } },
      ambr: { downlink: { value: NumberInt(1000000000), unit: NumberInt(0) },
              uplink:   { value: NumberInt(1000000000), unit: NumberInt(0) } },
      pcc_rule: [],
      _id: new ObjectId()
    }],
    _id: new ObjectId()
  }],
  security: { k: "$k", op: null, opc: "$opc", amf: "8000" },
  ambr: { downlink: { value: NumberInt(1000000000), unit: NumberInt(0) },
          uplink:   { value: NumberInt(1000000000), unit: NumberInt(0) } },
  access_restriction_data: 32,
  network_access_mode: 0,
  subscriber_status: 0,
  operator_determined_barring: 0,
  subscribed_rau_tau_timer: 12,
  __v: 0
}}, { upsert: true });
print((r.upsertedCount ? "added    " : "exists   ") + "$imsi");
EOF
}

cmd="${1:-help}"; shift || true

case "$cmd" in
  add)
    imsi="${1:-$DEFAULT_IMSI}"; k="${2:-$DEFAULT_K}"; opc="${3:-$DEFAULT_OPC}"
    check_imsi "$imsi"; check_hex K "$k"; check_hex OPC "$opc"
    mongo "$(upsert_js "$imsi" "${k^^}" "${opc^^}")"
    ;;

  add-range)
    [ $# -ge 2 ] || usage 1
    first="$1"; count="$2"; k="${3:-$DEFAULT_K}"; opc="${4:-$DEFAULT_OPC}"
    check_imsi "$first"; check_hex K "$k"; check_hex OPC "$opc"
    [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge 1 ] && [ "$count" -le 1000 ] \
        || die "COUNT must be 1-1000: '$count'"
    js=""
    for ((i = 0; i < count; i++)); do
        imsi=$(printf '%015d' $((10#$first + i)))
        check_imsi "$imsi"
        js+="$(upsert_js "$imsi" "${k^^}" "${opc^^}")"$'\n'
    done
    mongo "$js"        # one mongosh call for the whole range
    ;;

  list)
    mongo 'db.subscribers.find({}, {imsi: 1, _id: 0}).sort({imsi: 1}).forEach(s => print(s.imsi));
           print("total: " + db.subscribers.countDocuments());'
    ;;

  show)
    [ $# -eq 1 ] || usage 1; check_imsi "$1"
    mongo "s = db.subscribers.findOne({imsi: \"$1\"}, {_id: 0, 'slice._id': 0, 'slice.session._id': 0});
           s ? printjson(s) : (print('not found: $1'), quit(1));"
    ;;

  remove)
    [ $# -eq 1 ] || usage 1; check_imsi "$1"
    mongo "r = db.subscribers.deleteOne({imsi: \"$1\"});
           print((r.deletedCount ? 'removed  ' : 'not found ') + '$1');"
    ;;

  count)
    mongo 'print(db.subscribers.countDocuments())'
    ;;

  help|-h|--help) usage 0 ;;
  *) echo "unknown command: $cmd" >&2; usage 1 ;;
esac
