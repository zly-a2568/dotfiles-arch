#!/usr/bin/python
import sys
import os

desktop = os.environ["XDG_CURRENT_DESKTOP"]
ws_num = sys.argv[1]

if desktop=="niri":
    os.system("niri msg action focus-workspace {0}".format(ws_num))
if desktop=="mango":
    os.system("mmsg dispatch view,{0}".format(ws_num))


