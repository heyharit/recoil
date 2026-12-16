#!/usr/bin/env python3
"""
Lightweight WebSocket Room-Code Relay Server for RECOIL (2-4 Players).
Run locally or on any VPS/tunnel:
    pip install websockets
    python server/recoil_relay.py --port 8765
"""

import argparse
import asyncio
import json
import random
import string

try:
    import websockets
except ImportError:
    raise SystemExit("Install websockets first: pip install websockets")

ROOMS = {}  # room_code -> {"host_id": int, "next_id": int, "players": {id: {...}}}
RIQ_BOARD = {}  # player_key -> {"name", "riq", "stars", "elite"}


def gen_room_code():
    chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    for _ in range(50):
        code = "".join(random.choice(chars) for _ in range(4))
        if code not in ROOMS:
            return code
    return "R999"


async def broadcast_room_state(room_code):
    room = ROOMS.get(room_code)
    if not room:
        return
    plist = [
        {
            "id": p["id"],
            "name": p["name"],
            "arrows_left": p["arrows_left"],
            "moves": p["moves"],
            "finished": p["finished"],
            "finish_ms": p["finish_ms"],
        }
        for p in room["players"].values()
    ]
    for p in list(room["players"].values()):
        msg = json.dumps({
            "type": "room_state",
            "room": room_code,
            "you": p["id"],
            "host_id": room["host_id"],
            "players": plist,
        })
        try:
            await p["ws"].send(msg)
        except Exception:
            pass


async def broadcast_json(room_code, payload):
    room = ROOMS.get(room_code)
    if not room:
        return
    raw = json.dumps(payload)
    for p in list(room["players"].values()):
        try:
            await p["ws"].send(raw)
        except Exception:
            pass


async def handle_client(ws):
    cur_room = None
    cur_id = None
    try:
        async for raw in ws:
            try:
                msg = json.loads(raw)
            except Exception:
                continue
            kind = msg.get("type", "")

            if kind == "create":
                cur_room = gen_room_code()
                cur_id = 1
                ROOMS[cur_room] = {
                    "host_id": 1,
                    "next_id": 2,
                    "players": {
                        1: {
                            "id": 1,
                            "name": str(msg.get("name", "Host"))[:18],
                            "ws": ws,
                            "arrows_left": 0,
                            "moves": 0,
                            "finished": False,
                            "finish_ms": 0,
                        }
                    },
                }
                await broadcast_room_state(cur_room)

            elif kind == "join":
                rc = str(msg.get("room", "")).strip().upper()
                room = ROOMS.get(rc)
                if not room:
                    await ws.send(json.dumps({"type": "error", "message": f"Room {rc} not found."}))
                    continue
                if len(room["players"]) >= 4:
                    await ws.send(json.dumps({"type": "error", "message": "Room is full (4/4)."}))
                    continue
                cur_room = rc
                cur_id = room["next_id"]
                room["next_id"] += 1
                room["players"][cur_id] = {
                    "id": cur_id,
                    "name": str(msg.get("name", f"P{cur_id}"))[:18],
                    "ws": ws,
                    "arrows_left": 0,
                    "moves": 0,
                    "finished": False,
                    "finish_ms": 0,
                }
                await broadcast_room_state(cur_room)

            elif kind == "start_match" and cur_room in ROOMS:
                room = ROOMS[cur_room]
                if cur_id != room["host_id"]:
                    continue
                arrows = int(msg.get("arrows", 0))
                for p in room["players"].values():
                    p["arrows_left"] = arrows
                    p["moves"] = 0
                    p["finished"] = False
                    p["finish_ms"] = 0
                await broadcast_json(cur_room, {
                    "type": "start_match",
                    "seed": str(msg.get("seed", "")),
                    "arrows": arrows,
                })

            elif kind == "progress" and cur_room in ROOMS and cur_id in ROOMS[cur_room]["players"]:
                p = ROOMS[cur_room]["players"][cur_id]
                p["arrows_left"] = int(msg.get("arrows_left", 0))
                p["moves"] = int(msg.get("moves", 0))
                p["finished"] = bool(msg.get("finished", False))
                p["finish_ms"] = int(msg.get("finish_ms", 0))
                await broadcast_json(cur_room, {
                    "type": "progress",
                    "id": cur_id,
                    "arrows_left": p["arrows_left"],
                    "moves": p["moves"],
                    "finished": p["finished"],
                    "finish_ms": p["finish_ms"],
                })

            elif kind == "riq_submit":
                nm = str(msg.get("name", "Player"))[:18].strip() or "Player"
                riq_val = max(85, min(170, int(msg.get("riq", 85))))
                stars = max(0, int(msg.get("stars", 0)))
                elite = bool(msg.get("elite", False))
                RIQ_BOARD[nm.upper()] = {"name": nm, "riq": riq_val, "stars": stars, "elite": elite}
                top_list = sorted(RIQ_BOARD.values(), key=lambda x: (-x["riq"], -x["stars"]))[:50]
                await ws.send(json.dumps({"type": "riq_board", "entries": top_list}))

            elif kind == "riq_board":
                top_list = sorted(RIQ_BOARD.values(), key=lambda x: (-x["riq"], -x["stars"]))[:50]
                await ws.send(json.dumps({"type": "riq_board", "entries": top_list}))
    finally:
        if cur_room and cur_room in ROOMS and cur_id in ROOMS[cur_room]["players"]:
            room = ROOMS[cur_room]
            del room["players"][cur_id]
            if not room["players"]:
                del ROOMS[cur_room]
            else:
                if room["host_id"] == cur_id:
                    room["host_id"] = next(iter(room["players"].keys()))
                await broadcast_room_state(cur_room)


async def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    print(f"RECOIL Relay listening on ws://{args.host}:{args.port}")
    async with websockets.serve(handle_client, args.host, args.port):
        await asyncio.Future()


if __name__ == "__main__":
    asyncio.run(main())
