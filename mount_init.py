import os
from pathlib import Path

volume = Path('/data')
if not volume.is_mount():
    raise SystemExit('Attach a persistent disk at /data before starting')
if os.geteuid() == 0:
    os.chown(volume, 10001, 10001)
    os.chmod(volume, 0o700)
    os.setgroups([])
    os.setgid(10001)
    os.setuid(10001)
os.execvp('python', ['python', '/app/cloud.py'])
