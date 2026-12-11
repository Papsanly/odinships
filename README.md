# odinships - a multiplayer battleships terminal game over tcp written in odin

game has three modes: local, server and client

## local mode

play the game on one machine, in the same terminal window

```bash
odin run . -- local
```

## server mode

launch tcp server to which tcp clients will connect to play over the network

```bash
odin run . -- server
```

## client mode

launches tcp client - upon running prompts for the server host (ip address or hostname)

```bash
odin run . -- client
```

## enjoy!
