# Upload all three parts as a release
gh repo create rootfs --public --confirm

gh release create v1.0 \
  rootfs.part.aa \
  rootfs.part.ab \
  rootfs.part.ac \
  --repo xokn1032-create/rootfs \
  --title "Ruscalinux rootfs (split)" \
  --notes "Split archive of rusca-rootfs for proot.  
Join with: cat rootfs.part.* > rootfs.tar.gz"
