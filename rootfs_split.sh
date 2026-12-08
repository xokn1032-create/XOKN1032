# Split into 1900 MB pieces
split -b 1900M rootfs.tar.gz rootfs.part.

# Check the parts
ls -lh rootfs.part.*
