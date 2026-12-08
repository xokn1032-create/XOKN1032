cat << 'EOF' > miranda_get.sh
curl -L "https://hitem3dstatic.zaohaowu.net/jjewelry/web/model3ds/img2model3d/20261207/d38874e5b8714cbb8a5a187a86acf6e6/target/model/original/GLB0.glb?auth_key=4261085c14c87e2d255bc2150914dc49&t=1796765472&response-content-disposition=attachment%3bfilename=hitem3d.glb" -o miranda.glb
curl -L "https://hitem3dstatic.zaohaowu.net/jjewelry/web/model3ds/img2model3d/20261207/d38874e5b8714cbb8a5a187a86acf6e6/target/preview/model/original/GLB0.glb?auth_key=91f746beeb08dd6d76a4eefbdf9965a0&t=1796765472&response-content-disposition=attachment%3bfilename=hitem3d.glb" -o miranda2.glb
curl -L "https://hitem3dstatic.zaohaowu.net/jjewelry/web/model3ds/img2model3d/20261207/d38874e5b8714cbb8a5a187a86acf6e6/target/model/original/SMALL0.glb?auth_key=ad3ec6f41a5ddb5f11193c979b185d04&t=1796765472&response-content-disposition=attachment%3bfilename=hitem3d.glb" -o miranda3.glb
EOF
bash miranda_get.sh
