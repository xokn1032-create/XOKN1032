
#!/bin/sh

URL="https://cdimage.kali.org/kali-2026.3/kali-linux-2026.3-installer-amd64.iso"

curl -L -C - -o kali-linux-installer-amd64.iso "$URL"

sha256sum kali-linux-installer-amd64.iso
