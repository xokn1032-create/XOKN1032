proot -0 -r rootfs \
  -b /dev \
  -b /proc \
  -b /sys \
  -b /tmp \
  -b $HOME:/root \
  -w /root \
  /bin/bash --login
