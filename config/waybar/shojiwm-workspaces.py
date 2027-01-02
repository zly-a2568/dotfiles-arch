#!/usr/bin/env python3
import json
import os
import socket
import sys

SOCK = os.path.join(
    os.environ.get("XDG_RUNTIME_DIR", "/tmp"),
    f"shojiwm-{os.environ.get('WAYLAND_DISPLAY', 'wayland-0')}.sock",
)

def send_cmd(method, params=None):
    msg = {"method": method}
    if params is not None:
        msg["params"] = params
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.connect(SOCK)
        s.sendall((json.dumps(msg) + "\n").encode())
        s.close()
    except Exception:
        pass

def fmt(view):
    # Show workspaces for the first monitor in view; tooltip shows all monitors.
    monitors = view.get("monitors", []) if isinstance(view, dict) else []
    text_parts = []
    tooltip_lines = []
    for mon in monitors:
        mname = mon.get("name", "?")
        ws_parts = []
        for ws in mon.get("workspaces", []):
            idx = ws.get("index")
            active = ws.get("active", False)
            count = ws.get("windowCount", 0)
            if not active and count == 0:
                continue
            label = f"[{idx}]" if active else str(idx)
            ws_parts.append(label)
        if ws_parts:
            tooltip_lines.append(f"{mname}: {' '.join(ws_parts)}")
            # prefer current monitor if marked? no field; show all compactly
            text_parts.extend([f"{mname}:{' '.join(ws_parts)}"] if len(monitors) > 1 else ws_parts)
    if not text_parts:
        text_parts = ["1"]
    return {
        "text": " ".join(text_parts),
        "tooltip": "\n".join(tooltip_lines) if tooltip_lines else "ShojiWM workspaces",
        "class": "shojiwm-workspaces",
    }

def main():
    # One-shot commands via argv for click/scroll bindings.
    if len(sys.argv) > 1:
        cmd = sys.argv[1]
        if cmd == "next":
            send_cmd("workspaces.switch", {"direction": 1})
        elif cmd == "prev":
            send_cmd("workspaces.switch", {"direction": -1})
        elif cmd == "toggle-tiling":
            send_cmd("workspaces.toggleTiling", {})
        return

    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.connect(SOCK)
    f = s.makefile("rw", buffering=1)
    f.write('{"id":1,"method":"workspaces.get"}\n')
    f.flush()
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            msg = json.loads(line)
        except Exception:
            continue
        if msg.get("id") == 1 and "result" in msg:
            print(json.dumps(fmt(msg["result"]), ensure_ascii=False), flush=True)
        elif msg.get("event") == "workspaces.changed":
            print(json.dumps(fmt(msg.get("payload")), ensure_ascii=False), flush=True)

if __name__ == "__main__":
    try:
        main()
    except Exception:
        # Keep waybar module from spamming errors if socket is unavailable.
        if len(sys.argv) == 1:
            print(json.dumps({"text": "ws", "tooltip": "ShojiWM IPC unavailable"}), flush=True)
            sys.stdout.flush()
            try:
                # stay alive quietly
                import time
                while True:
                    time.sleep(60)
            except Exception:
                pass
