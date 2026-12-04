#!/usr/bin/env python3
# Compatibility wrapper: render-default-theme.py [wallpaper] [dark|light]
import os, sys
here = os.path.dirname(os.path.abspath(__file__))
image = sys.argv[1] if len(sys.argv) > 1 else ""
mode = sys.argv[2] if len(sys.argv) > 2 else "dark"
os.execvp(sys.executable, [sys.executable, os.path.join(here, "render-theme.py"), "--fallback", mode, image])
