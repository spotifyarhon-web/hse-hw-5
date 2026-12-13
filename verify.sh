#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/starter"
exec > >(tee ../evidence.txt) 2>&1
url=http://127.0.0.1:8000/mcp

rpc() {
    curl -fsSi --max-time 10 "$url" \
      -H 'Content-Type: application/json' \
      -H 'Accept: application/json, text/event-stream' "$@"
}

ready() {
    for attempt in {1..30}; do
        if curl -fsS --max-time 1 -o /dev/null http://127.0.0.1:8000/healthz; then
            return
        fi
        sleep 1
    done
    return 1
}

check_mcp() {
    printf '\ninitialize\n'
    response=$(rpc --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"hw5-curl","version":"1.0"}}}')
    printf '%s\n' "$response"
    protocol=$(printf '%s\n' "$response" | tail -n 1 | python3.14 -c 'import json,sys; print(json.load(sys.stdin)["result"]["protocolVersion"])')
    header="MCP-Protocol-Version: $protocol"
    printf '\nnotifications/initialized\n'
    rpc -H "$header" --data '{"jsonrpc":"2.0","method":"notifications/initialized"}'
    printf '\ntools/list\n'
    rpc -H "$header" --data '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
    printf '\ntools/call ping\n'
    rpc -H "$header" --data '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"ping","arguments":{}}}'
    printf '\ntools/call orbit\n'
    rpc -H "$header" --data '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"lookup_club_room","arguments":{"club_id":"orbit"}}}'
    printf '\ntools/call ORBIT\n'
    rpc -H "$header" --data '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"lookup_club_room","arguments":{"club_id":"ORBIT"}}}'
    printf '\n'
}

python3.14 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m unittest discover -s tests -v
.venv/bin/python server.py --host 127.0.0.1 --port 8000 > ../server.log 2>&1 &
server_pid=$!
trap 'kill "$server_pid" 2>/dev/null || true' EXIT
printf '\nЛокальный сервер\n'
ready
check_mcp
kill "$server_pid"
wait "$server_pid" || true
trap - EXIT

printf '\nDocker\n'
docker build -t hw5-club-schedule .
docker run --rm -d --name hw5-club-schedule -p 127.0.0.1:8000:8000 hw5-club-schedule
docker ps --filter name=hw5-club-schedule
ready
check_mcp
