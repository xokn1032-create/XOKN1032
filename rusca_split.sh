# Split into 1900 MB pieces
split -b 1900M rusca-rootfs.tar.gz rusca-rootfs.part.

# Check the parts
ls -lh rusca-rootfs.part.*
