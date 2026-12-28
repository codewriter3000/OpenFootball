# Prompt: build the Open Football relay server

Everything below the line is the prompt. Paste it into an agent working in a new, empty repository.

The **Protocol** section is also the contract that the game's client ([scripts/net](../../scripts/net)) is written against. If it changes, change it here and in both repositories.

---

# Build a relay server for Open Football online games

## What you are building

Open Football is an American football game made in Godot 4. Its client already supports online play and speaks the protocol below. You are building the server: a small WebSocket service that pairs two players and passes messages between them, plus the CloudFormation template and instructions to run it on one EC2 instance.

The server contains no game code. Both players' computers run the same deterministic match from the same random seed and send each other only their button presses, 60 times a second. The server must therefore deliver every message, in order and quickly, and must never look inside one. The rules of football can then change without the server being touched.

What matters, in this order:

1. A match message is never lost, duplicated or reordered, including across a dropped connection.
2. Low added delay. Forward each message at once; never batch or wait on a timer.
3. It runs unattended on a very small instance and cannot be knocked over by one bad client.

## Ground rules

- **Do not create, change or delete anything in AWS, and do not spend money, unless the user has explicitly said yes to that specific action.** Write the template and the instructions; the user runs them, or asks you to.
- **Do not change the protocol on your own.** The client is already written. If something in it is wrong, unclear or impossible, stop and tell the user what you would change and why.
- Out of scope: accounts, rankings, chat, a database, spectators, more than one server process, and any inspection of match messages.
- Do not commit secrets, AWS account ids or IP addresses.

## Technology

- Rust, stable toolchain, `tokio`, and a maintained WebSocket library such as `tokio-tungstenite` or `axum`. Check the current documentation of whatever you pick.
- One statically linked binary for `aarch64-unknown-linux-musl`. The development machine is x86-64 Linux with Docker, so set up cross-compilation, or build in CI.
- All state in memory. A restart ends the games in progress, which is acceptable.
- Configuration by environment variables with sensible defaults: listen address, and every limit named below.

## Protocol, version 1

One WebSocket endpoint, `/ws`. In production it is `wss://` through a TLS proxy on the same machine; for development it must also work as plain `ws://`.

- **Text frames** are control messages between one client and the server: a JSON object with a string field `t` naming the type.
- **Binary frames** are match messages from one player to the other.

Ignore unknown fields in a control message. An unknown `t` is a `bad_message`.

### Client to server

| `t` | Fields | Allowed when | Meaning |
|---|---|---|---|
| `hello` | `protocol` (int), `compat` (string, 1 to 64 bytes) | first message | Must arrive within 5 seconds of connecting |
| `create` | | idle | Open a room and wait in it |
| `join` | `code` (string) | idle | Enter somebody's room |
| `quick` | | idle | Wait for any opponent |
| `cancel` | | hosting, queued | Stop waiting. Ignored in any other state |
| `resume` | `token` (string), `last_seq` (int) | idle | Take back a place in a match after losing the connection |
| `leave` | | in a match | End the match for both. Ignored in any other state |

### Server to client

| `t` | Fields | Meaning |
|---|---|---|
| `welcome` | `protocol` (int) | Answers `hello`; the client is now idle |
| `room` | `code` (string) | Answers `create`; the client is now hosting |
| `queued` | | Answers `quick` when nobody was waiting |
| `idle` | | Answers `cancel` |
| `matched` | `role` (`"host"` or `"guest"`), `token` (string), `grace` (int, seconds) | Sent to both players when they are paired |
| `resumed` | `last_seq` (int) | Answers `resume`: the highest sequence number the server has received from this player, or 0 |
| `peer_dropped` | `grace` (int, seconds) | The other player's connection is lost. He has this long to come back |
| `peer_back` | | He is back |
| `closed` | `reason` (string) | The room or match is over. The connection stays open and the client is idle again |
| `error` | `code` (string), `message` (string, for logs) | See below |

`closed` reasons: `left` (this client left), `peer_left`, `peer_lost` (he did not come back in time), `expired`, `lost` (messages needed for a resume are gone), `bad_seq`, `server_shutdown`.

When the server is going to close the connection after an `error` or a `closed`, it must send the message, wait half a second, and only then start the WebSocket close. The client's WebSocket library discards unread messages when a close arrives together with them. For the same reason a client's last message may be followed at once by its close: read everything that came before the close before acting on it.

`error` codes:

| `code` | When | Connection |
|---|---|---|
| `bad_message` | Not valid JSON, a missing or wrongly typed field, an unknown `t`, or too large | closed |
| `unsupported_protocol` | `protocol` is not 1 | closed |
| `rate_limited` | A message limit was exceeded | closed |
| `too_many_attempts` | Too many failed joins from this address | stays open |
| `bad_state` | A message that is not allowed in the present state | stays open |
| `room_not_found` | No such room, or it is already full | stays open |
| `version_mismatch` | The room's host has a different `compat` | stays open; the room is not affected |
| `server_full` | The limit on rooms or connections is reached | stays open for rooms, closed for connections |
| `no_match` | `resume` with an unknown token, or for a match that has ended | stays open |

### Pairing

- `compat` identifies the game's version. Compare it only for equality. Players with different values are never paired.
- **Rooms.** A code is 6 characters from `ABCDEFGHJKMNPQRSTUVWXYZ23456789` (no I, L, O, 0 or 1), drawn from a cryptographically secure generator and unique among open rooms. Accept codes in either case. The room's creator is `host`, the one who joins is `guest`. A room nobody joins is closed as `expired` after 15 minutes. If the host's connection drops while waiting, the room goes at once.
- **Quick match.** One first-in, first-out queue for each `compat`. Whoever waited longest is `host`. Remove a client from the queue the moment its connection drops.
- A client is in at most one room, queue or match.
- `token` is at least 128 random bits as lower-case hex, different for each player and each match. Treat it as a secret: never log it.

### Match messages

A binary frame is:

| Bytes | Content |
|---|---|
| 0 to 3 | Sequence number, unsigned 32-bit, little-endian |
| 4 onward | Payload, opaque to the server |

- Each player numbers his own messages 1, 2, 3 and so on from the start of each match. The two directions are independent.
- The server forwards the whole frame unchanged, sequence number included.
- If a number is not higher than the last one received from that player, drop the frame silently: it is a repeat after a resume.
- If a number skips ahead, end the match for both with `closed`, reason `bad_seq`.
- A frame with fewer than 4 bytes is a `bad_message`.
- Drop, silently, binary frames from a client that is not in a match. They cross with `closed` on the wire.

### Losing a connection and resuming

For each direction of each match, keep the most recent messages: up to 4096 of them or 1 MiB, whichever is reached first, dropping the oldest. Keep them even after sending, because a message written to a socket may never have arrived.

When a player's connection is lost during a match:

1. Send the other player `peer_dropped` and start a timer of `grace` seconds (30).
2. Go on accepting messages from the other player and buffer them.
3. The lost player connects again, sends `hello`, and after `welcome` sends `resume` with his token and the highest sequence number he has received (0 if none).
4. Send him `resumed`, then every buffered message for him above his `last_seq`, in order, and then new ones as they come. Nothing new may overtake the buffered ones.
5. Send the other player `peer_back`. The returning player sends again whatever the server had not received, judged by `resumed`.

Also:

- If the messages he needs have been dropped from the buffer, end the match for both as `lost`.
- If the timer runs out, end the match: the remaining player gets `closed`, reason `peer_lost`.
- Both players may be away at once. Each has his own timer, and the first to run out ends the match.
- A `resume` may arrive while the server still believes the old connection is alive. The new connection wins: close the old one with WebSocket close code 4001, and do not treat that as leaving. The other player need not be told.
- `leave` ends the match at once. The one who leaves gets `closed` with `left`, the other gets `peer_left`.
- A clean WebSocket close without `leave` counts as a lost connection, not as leaving.

### Keeping connections alive

Send a WebSocket ping every 5 seconds. If nothing at all has arrived from a client for 12 seconds, treat its connection as lost. Answer the client's own pings.

### Example

```
A> {"t":"hello","protocol":1,"compat":"0.1.0/4.8.0"}
A< {"t":"welcome","protocol":1}
A> {"t":"create"}
A< {"t":"room","code":"K7MPQ2"}
B> {"t":"hello","protocol":1,"compat":"0.1.0/4.8.0"}
B< {"t":"welcome","protocol":1}
B> {"t":"join","code":"k7mpq2"}
A< {"t":"matched","role":"host","token":"9f...","grace":30}
B< {"t":"matched","role":"guest","token":"41...","grace":30}
A> 01 00 00 00 | payload
B< 01 00 00 00 | payload
(B loses the network having received number 1; A sends numbers 2 and 3)
A< {"t":"peer_dropped","grace":30}
B> {"t":"hello","protocol":1,"compat":"0.1.0/4.8.0"}      on a new connection
B< {"t":"welcome","protocol":1}
B> {"t":"resume","token":"41...","last_seq":1}
B< {"t":"resumed","last_seq":0}
B< 02 00 00 00 | payload
B< 03 00 00 00 | payload
A< {"t":"peer_back"}
A> {"t":"leave"}
A< {"t":"closed","reason":"left"}
B< {"t":"closed","reason":"peer_left"}
```

## Limits

Make each a setting, with these defaults:

| Limit | Default |
|---|---|
| Text frame | 4 KiB |
| Binary frame | 256 KiB |
| Messages from one client | 200 a second sustained, bursts of 5000 |
| Bytes from one client | 64 KiB a second sustained, bursts of 2 MiB |
| Connections from one address | 10 |
| Failed joins from one address | 10 a minute |
| Connections in all | 1000 |
| Rooms and matches in all | 500 |
| Length of a match | 4 hours, then `expired` |

- Set `TCP_NODELAY` on every socket.
- A client that reads too slowly must not make the server's memory grow without limit or delay anybody else. Bound its outgoing queue; when that is full, treat the connection as lost.
- The client's address is the socket's, except for connections from the loopback proxy, where it comes from `X-Forwarded-For`. Never trust that header from anywhere else.

## Operation

- `GET /healthz` returns 200 and a small JSON object with the version, uptime, and the number of connections, waiting rooms and matches. No addresses, codes or tokens.
- Structured logs to standard output: matches starting and ending with the reason and duration, errors, and limits being hit. Never log tokens, room codes, payloads or client addresses.
- On `SIGTERM`, stop accepting connections, send every client `closed` with `server_shutdown`, and exit within 5 seconds.

## Hosting on EC2

Write one CloudFormation template that a person can upload in the AWS console:

- One Graviton instance, type a parameter (`t4g.nano` by default, if your load test shows that is enough). The newest Amazon Linux arm64 image through the public SSM parameter, not a fixed image id.
- An Elastic IP. A security group open on 80 and 443 only. **No port 22**: access is through SSM Session Manager, with an instance role that has only what that needs.
- IMDSv2 required, an encrypted gp3 root volume, automatic security updates.
- The server under `systemd` as an unprivileged user, sandboxed, restarted if it fails, and listening on loopback only.
- Caddy in front for TLS, with automatic certificates, proxying `/ws` and `/healthz` and nothing else. Make sure it neither buffers nor times out a long-lived WebSocket.
- Parameters: domain name, optional Route 53 hosted zone id (create the DNS record only when it is given), instance type, URL of the server binary and its SHA-256. The instance must refuse a binary whose hash does not match.
- Signal success to CloudFormation only once `/healthz` answers locally, so a broken install fails visibly.
- Outputs: the public IP address, the `wss://` address to type into the game, and the command that opens a Session Manager shell.

If no hosted zone is given, the domain cannot point at the Elastic IP before the stack exists. Handle that order: the stack must still succeed, and Caddy must obtain the certificate once the DNS record appears.

Write `DEPLOY.md` for somebody who has an AWS account but little AWS experience: what to have ready, publishing the binary, creating the stack, pointing the domain, checking that it works, updating to a new version, going back to the previous one, reading the logs, and deleting everything. Include the monthly cost for the default settings with the instance, the public IPv4 address, the disk and the data transfer listed separately. Take the prices from AWS's current pricing pages, and say which region and date they are from.

One player sends about 60 small messages a second. Work out the traffic for one match from measured packet sizes and include it.

## Tests

- Unit tests for the room codes, the limits and the resume buffer.
- Integration tests with real WebSocket clients against a running server:
  - both kinds of pairing, and who is host;
  - each `error` code and each `closed` reason;
  - `compat` mismatch in a room and in the queue;
  - 10,000 numbered messages each way, arriving complete and in order;
  - a connection cut without warning at random moments while both sides are sending, repeatedly, with nothing lost, repeated or out of order after each resume;
  - a resume while the old connection still looks alive;
  - both players away at once, and the grace period running out;
  - a client that stops reading, while another match goes on undisturbed.
- A load test you can run by hand: N matches at 60 messages a second each way, reporting the added delay (median, 99th percentile, worst) and the server's CPU and memory. Report real numbers, and say what machine they came from.
- `cargo fmt --check`, `cargo clippy -- -D warnings`, and `cfn-lint` on the template, all clean and all in CI.

## Finished when

- Every test above passes, and you have shown the output.
- The server runs locally with one command, described in `README.md`, on `ws://localhost:8080/ws`, so the game can be tried against it before anything is deployed.
- `DEPLOY.md` and the template are ready for the user. Say plainly that they have not been tried on real AWS unless they have.

Start by reading this through and telling the user about anything in the protocol that is ambiguous or that you think is a mistake. Then plan, and build.
