#!/bin/bash
cd "$(dirname "$0")"; install -d /usr/local/lib/bateria-real; install -m644 bateria-real.aml /usr/local/lib/bateria-real/; install -m755 bateria-real /usr/local/bin/; install -m644 bateria-real.service /etc/systemd/system/; systemctl daemon-reload
