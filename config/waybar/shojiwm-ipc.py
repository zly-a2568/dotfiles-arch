#!/usr/bin/env python3
import json
import os
import socket
import sys
import time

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

def workspaces_text(view):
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
            ws_parts.append(f"[{idx}]" if active else str(idx))
        if ws_parts:
            tooltip_lines.append(f"{mname}: {' '.join(ws_parts)}")
            if len(monitors) > 1:
                text_parts.append(f"{mname}:{' '.join(ws_parts)}")
            else:
                text_parts.extend(ws_parts)
    if not text_parts:
        text_parts = ["1"]
    return {
        "text": " ".join(text_parts),
        "tooltip": "\n".join(tooltip_lines) if tooltip_lines else "ShojiWM workspaces",
        "class": "shojiwm-workspaces",
    }

def window_text(view):
    monitors = view.get("monitors", []) if isinstance(view, dict) else []
    current = view.get("currentMonitor")
    # Prefer focused window on current monitor, else any focused window.
    ordered = []
    for mon in monitors:
        if mon.get("name") == current:
            ordered.insert(0, mon)
        else:
            ordered.append(mon)
    title = ""
    app = ""
    for mon in ordered:
        for ws in mon.get("workspaces", []):
            for w in ws.get("windows", []):
                if w.get("focused"):
                    title = w.get("title") or ""
                    app = w.get("appId") or ""
                    break
            if title:
                break
        if title:
            break
    if not title:
        return {"text": "", "tooltip": "No focused window", "class": "empty"}
    shown = title if len(title) <= 60 else title[:57] + "..."
    tip = f"{app}\n{title}" if app else title
    return {"text": shown, "tooltip": tip, "class": "window"}

def emit(mode, view):
    if mode == "window":
        print(json.dumps(window_text(view), ensure_ascii=False), flush=True)
    else:
        print(json.dumps(workspaces_text(view), ensure_ascii=False), flush=True)

def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "workspaces"
    if mode in ("next", "prev", "toggle-tiling"):
        params = {"direction": 1} if mode == "next" else {"direction": -1} if mode == "prev" else {}
        send_cmd("workspaces.toggleTiling" if mode == "toggle-tiling" else "workspaces.switch", params)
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
            emit(mode, msg["result"])
        elif msg.get("event") == "workspaces.changed":
            emit(mode, msg.get("payload"))

if __name__ == "__main__":
    try:
        main()
    except Exception:
        mode = sys.argv[1] if len(sys.argv) > 1 else "workspaces"
        if mode not in ("next", "prev", "toggle-tiling"):
            print(json.dumps({"text": "" if mode == "window" else "ws", "tooltip": "ShojiWM IPC unavailable"}), flush=True)
            sys.stdout.flush()
            try:
                while True:
                    time.sleep(60)
            except Exception:
                pass
