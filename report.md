# ДЗ 5. Свой инструмент для ассистента

[Условие и исходный starter](https://github.com/Nikfilk2030/missing_semester_hse_cs/tree/main/2026/amcs/year_1/hw_5)

## На 4. Локальный обмен MCP

Из каталога `starter` в первом терминале:

```bash
python3.14 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python server.py --host 127.0.0.1 --port 8000
```

Во втором терминале:

```bash
url=http://127.0.0.1:8000/mcp

curl -sS -i "$url" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"hw5-curl","version":"1.0"}}}'
```

В следующих запросах `protocol` должен совпадать с `result.protocolVersion` из ответа сервера. Для версии, указанной в задании:

```bash
protocol=2025-11-25

curl -sS -i "$url" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -H "MCP-Protocol-Version: $protocol" \
  --data '{"jsonrpc":"2.0","method":"notifications/initialized"}'

curl -sS -i "$url" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -H "MCP-Protocol-Version: $protocol" \
  --data '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'

curl -sS -i "$url" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -H "MCP-Protocol-Version: $protocol" \
  --data '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"ping","arguments":{}}}'
```

У `ping` нет обязательных параметров, поэтому в `arguments` передаётся пустой объект. Уведомление отправляется без `id`; ожидается HTTP 202 с пустым телом.

Сервер согласовал версию `2025-11-25`.

```text
initialize
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:22:00 GMT
server: uvicorn
content-type: application/json
content-length: 275

{"jsonrpc":"2.0","id":1,"result":{"capabilities":{"prompts":{"listChanged":false},"resources":{"listChanged":false,"subscribe":false},"tools":{"listChanged":false}},"protocolVersion":"2025-11-25","serverInfo":{"name":"Клубное расписание","version":"0.1.0"}}}

notifications/initialized
HTTP/1.1 202 Accepted
date: Sun, 13 Dec 2026 15:22:00 GMT
server: uvicorn
content-type: application/json
content-length: 0


tools/list
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:22:00 GMT
server: uvicorn
content-type: application/json
content-length: 767

{"jsonrpc":"2.0","id":2,"result":{"tools":[{"description":"Проверить связь с сервером","inputSchema":{"properties":{},"type":"object","title":"pingArguments"},"name":"ping","outputSchema":{"properties":{"result":{"title":"Result","type":"string"}},"required":["result"],"type":"object","title":"pingOutput"}},{"description":"Найти аудиторию клуба по точному идентификатору","inputSchema":{"properties":{"club_id":{"title":"Club Id","type":"string"}},"required":["club_id"],"type":"object","title":"lookup_club_roomArguments"},"name":"lookup_club_room","outputSchema":{"properties":{"result":{"title":"Result","type":"string"}},"required":["result"],"type":"object","title":"lookup_club_roomOutput"}}]}}
tools/call ping
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:22:00 GMT
server: uvicorn
content-type: application/json
content-length: 131

{"jsonrpc":"2.0","id":3,"result":{"content":[{"text":"pong","type":"text"}],"isError":false,"structuredContent":{"result":"pong"}}}
```

## На 6. Поиск аудитории

`lookup_club_room` сравнивает `club_id` с идентификатором в расписании посимвольно, с учётом регистра. При совпадении возвращает `room`. Если записи нет, возвращает строку «Клуб не найден». Инструмент зарегистрирован рядом с `ping`.

Фактический результат команды `python3 -m unittest discover -s tests -v` из `starter`:

```text
test_all_clubs (test_lookup.LookupTests.test_all_clubs) ... ok
test_lookup_is_case_sensitive (test_lookup.LookupTests.test_lookup_is_case_sensitive) ... ok
test_unknown_club (test_lookup.LookupTests.test_unknown_club) ... ok
test_ping (test_ping.PingTests.test_ping) ... ok

----------------------------------------------------------------------
Ran 4 tests in 0.000s

OK
```

После инициализации из предыдущего раздела вызовы поиска можно проверить так:

```bash
curl -sS -i "$url" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -H "MCP-Protocol-Version: $protocol" \
  --data '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"lookup_club_room","arguments":{"club_id":"orbit"}}}'

curl -sS -i "$url" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -H "MCP-Protocol-Version: $protocol" \
  --data '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"lookup_club_room","arguments":{"club_id":"ORBIT"}}}'
```

По `inputSchema` поиск принимает строковый параметр `club_id`. В `tools/list` выше видны оба инструмента. Оба вызова поиска вернули `isError: false`.

```text
tools/call orbit
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:22:00 GMT
server: uvicorn
content-type: application/json
content-length: 135

{"jsonrpc":"2.0","id":4,"result":{"content":[{"text":"Б-204","type":"text"}],"isError":false,"structuredContent":{"result":"Б-204"}}}
tools/call ORBIT
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:22:00 GMT
server: uvicorn
content-type: application/json
content-length: 175

{"jsonrpc":"2.0","id":5,"result":{"content":[{"text":"Клуб не найден","type":"text"}],"isError":false,"structuredContent":{"result":"Клуб не найден"}}}
```

## На 8. Docker на MacBook

Остановить локальный Python-сервер перед запуском контейнера на том же порту. Команды из `starter`:

```bash
docker build -t hw5-club-schedule .
docker run --rm -d --name hw5-club-schedule -p 127.0.0.1:8000:8000 hw5-club-schedule
docker ps --filter name=hw5-club-schedule
```

В контейнере сервер слушает `0.0.0.0:8000`. Docker публикует порт только на `127.0.0.1` MacBook. Для проверки повторить обмен из предыдущих разделов с тем же `url`.

Фактический вывод `docker ps` и обмен MCP в контейнере.

```text
CONTAINER ID   IMAGE               COMMAND                  CREATED                  STATUS                  PORTS                      NAMES
755b81559ff8   hw5-club-schedule   "python server.py --…"   Less than a second ago   Up Less than a second   127.0.0.1:8000->8000/tcp   hw5-club-schedule
```

```text
initialize
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:23:04 GMT
server: uvicorn
content-type: application/json
content-length: 275

{"jsonrpc":"2.0","id":1,"result":{"capabilities":{"prompts":{"listChanged":false},"resources":{"listChanged":false,"subscribe":false},"tools":{"listChanged":false}},"protocolVersion":"2025-11-25","serverInfo":{"name":"Клубное расписание","version":"0.1.0"}}}

notifications/initialized
HTTP/1.1 202 Accepted
date: Sun, 13 Dec 2026 15:23:04 GMT
server: uvicorn
content-type: application/json
content-length: 0


tools/list
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:23:04 GMT
server: uvicorn
content-type: application/json
content-length: 767

{"jsonrpc":"2.0","id":2,"result":{"tools":[{"description":"Проверить связь с сервером","inputSchema":{"properties":{},"type":"object","title":"pingArguments"},"name":"ping","outputSchema":{"properties":{"result":{"title":"Result","type":"string"}},"required":["result"],"type":"object","title":"pingOutput"}},{"description":"Найти аудиторию клуба по точному идентификатору","inputSchema":{"properties":{"club_id":{"title":"Club Id","type":"string"}},"required":["club_id"],"type":"object","title":"lookup_club_roomArguments"},"name":"lookup_club_room","outputSchema":{"properties":{"result":{"title":"Result","type":"string"}},"required":["result"],"type":"object","title":"lookup_club_roomOutput"}}]}}
tools/call ping
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:23:04 GMT
server: uvicorn
content-type: application/json
content-length: 131

{"jsonrpc":"2.0","id":3,"result":{"content":[{"text":"pong","type":"text"}],"isError":false,"structuredContent":{"result":"pong"}}}
tools/call orbit
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:23:04 GMT
server: uvicorn
content-type: application/json
content-length: 135

{"jsonrpc":"2.0","id":4,"result":{"content":[{"text":"Б-204","type":"text"}],"isError":false,"structuredContent":{"result":"Б-204"}}}
tools/call ORBIT
HTTP/1.1 200 OK
date: Sun, 13 Dec 2026 15:23:04 GMT
server: uvicorn
content-type: application/json
content-length: 175

{"jsonrpc":"2.0","id":5,"result":{"content":[{"text":"Клуб не найден","type":"text"}],"isError":false,"structuredContent":{"result":"Клуб не найден"}}}
```

После проверки контейнер можно остановить командой `docker stop hw5-club-schedule`.
