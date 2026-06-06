#!/bin/sh
# setup-entware.sh - install Entware on the stock Creality Hi to get a real package
# manager and the dev tools Creality stripped out (opkg, wget, git, nano, vim, htop,
# tcpdump, gdb, strace, less, ...).
#
# Entware installs to /opt, symlinked to /mnt/UDISK/entware, so it lives on the UDISK
# and never touches the stock rootfs. Removing the symlink and the folder undoes it.
#
# The stock Hi has python3 but no wget or curl, so this bootstraps with a small python3
# wget shim, then lets Entware install a real wget.
#
# Run as root ON THE PRINTER with internet reachable. If you also plan to enable the
# privacy lockdown, run this FIRST (the lockdown blocks the downloads this needs).

set -e
ARCH=armv7sf-k3.2
command -v python3 >/dev/null 2>&1 || { echo "ABORT: no python3 on this system"; exit 1; }

echo "== /opt -> /mnt/UDISK/entware (persistent on the UDISK) =="
mkdir -p /mnt/UDISK/entware
if [ ! -e /opt ]; then
    ln -s /mnt/UDISK/entware /opt
elif [ -L /opt ]; then
    :   # already a symlink, leave it
elif [ -d /opt ] && [ -z "$(ls -A /opt 2>/dev/null)" ]; then
    rmdir /opt && ln -s /mnt/UDISK/entware /opt
else
    echo "NOTE: /opt already exists and is not empty; leaving it in place"
fi
ls -ld /opt

echo "== python3 wget shim (the stock Hi has no wget/curl) =="
mkdir -p /tmp/ew
cat > /tmp/ew/wget <<'PYEOF'
#!/usr/bin/env python3
import sys, urllib.request
a = sys.argv[1:]; out = None; url = None; i = 0
while i < len(a):
    x = a[i]
    if x == '-O':
        out = a[i + 1]; i += 2; continue
    if x.startswith('http'):
        url = x
    i += 1
if not url:
    sys.stderr.write('shim-wget: no URL in %r\n' % a); sys.exit(2)
req = urllib.request.Request(url, headers={'User-Agent': 'Wget/1.0'})
data = urllib.request.urlopen(req, timeout=90).read()
if out in (None, '-'):
    sys.stdout.buffer.write(data)
else:
    open(out, 'wb').write(data)
    sys.stderr.write('shim-wget: %d bytes -> %s\n' % (len(data), out))
PYEOF
chmod +x /tmp/ew/wget

echo "== fetch and run the Entware installer (through the shim) =="
PATH=/tmp/ew:$PATH wget -O /tmp/ew/generic.sh "http://bin.entware.net/$ARCH/installer/generic.sh"
PATH=/tmp/ew:$PATH sh /tmp/ew/generic.sh

echo "== install dev tools =="
/opt/bin/opkg update
/opt/bin/opkg install wget-ssl git git-http nano vim htop tcpdump gdb strace less diffutils openssh-sftp-server

echo "== PATH on interactive login =="
grep -q /opt/bin /etc/profile 2>/dev/null || \
    printf '\n# Entware\nexport PATH=/opt/bin:/opt/sbin:$PATH\n' >> /etc/profile

echo "== keep scp/sftp working =="
mkdir -p /usr/libexec
[ -e /opt/libexec/sftp-server ] && ln -sf /opt/libexec/sftp-server /usr/libexec/sftp-server
# Entware's sftp-server resolves users via its own /opt/etc/passwd; give it a root entry.
grep -q '^root:' /opt/etc/passwd 2>/dev/null || echo 'root:x:0:0:root:/root:/bin/ash' >> /opt/etc/passwd
grep -q '^root:' /opt/etc/group  2>/dev/null || echo 'root:x:0:' >> /opt/etc/group

echo "== boot persistence =="
cat > /etc/init.d/entware <<'INITEOF'
#!/bin/sh /etc/rc.common
START=99
STOP=10
start() { [ -x /opt/etc/init.d/rc.unslung ] && /opt/etc/init.d/rc.unslung start; }
stop()  { [ -x /opt/etc/init.d/rc.unslung ] && /opt/etc/init.d/rc.unslung stop; }
INITEOF
chmod +x /etc/init.d/entware
/etc/init.d/entware enable 2>/dev/null || true

echo
echo "== DONE =="
echo "Log out and back in for the PATH, or call tools directly as /opt/bin/<tool>."
echo "Install more later with:  opkg update && opkg install <package>"
echo "If you enable the privacy lockdown, run 'lan-lockdown off' before opkg/pip and 'lan-lockdown on' after."
