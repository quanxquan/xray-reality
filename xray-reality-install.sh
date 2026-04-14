#!/bin/bash
# =====================================================================
# Xray VLESS-Reality-Vision 一键安装配置脚本
# 支持: Debian / Ubuntu / CentOS
# 用法: bash xray-reality-install.sh
# =====================================================================

set -e

# ---------- 颜色 ----------
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}  Xray VLESS-Reality-Vision 一键部署脚本   ${NC}"
echo -e "${BLUE}============================================${NC}"

# ---------- 必须 root ----------
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}请使用 root 用户运行本脚本 (sudo bash $0)${NC}"
    exit 1
fi

# ---------- 参数配置 ----------
PORT="${PORT:-8443}"                              # 监听端口, 可通过环境变量覆盖: PORT=8443 bash xxx.sh
SNI="${SNI:-www.microsoft.com}"                  # 伪装域名 (Reality dest / serverNames)
DEST="${DEST:-${SNI}:443}"                       # 回落目标
SHORT_ID="$(openssl rand -hex 8)"                # 8 字节随机 shortId
EMAIL="user@xray.local"

# ---------- 安装依赖 ----------
echo -e "${YELLOW}[1/5] 安装依赖...${NC}"
if command -v apt >/dev/null 2>&1; then
    apt update -y >/dev/null 2>&1
    apt install -y curl unzip openssl jq >/dev/null 2>&1
elif command -v yum >/dev/null 2>&1; then
    yum install -y curl unzip openssl jq >/dev/null 2>&1
fi

# ---------- 安装 Xray ----------
echo -e "${YELLOW}[2/5] 安装/更新 Xray 核心...${NC}"
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install >/dev/null 2>&1

# ---------- 生成 UUID / Reality 密钥对 ----------
echo -e "${YELLOW}[3/5] 生成 UUID 与 Reality 密钥...${NC}"
UUID="$(/usr/local/bin/xray uuid)"
KEYPAIR="$(/usr/local/bin/xray x25519)"
PRIVATE_KEY="$(echo "$KEYPAIR" | awk -F': ' '/Private|PrivateKey/ {print $2}' | head -n1)"
PUBLIC_KEY="$(echo "$KEYPAIR"  | awk -F': ' '/Public|Password/   {print $2}' | head -n1)"

# ---------- 写入配置 ----------
echo -e "${YELLOW}[4/5] 写入 /usr/local/etc/xray/config.json ...${NC}"
mkdir -p /usr/local/etc/xray
cat > /usr/local/etc/xray/config.json <<EOF
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "listen": "0.0.0.0",
      "port": ${PORT},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${UUID}",
            "flow": "xtls-rprx-vision",
            "email": "${EMAIL}"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "${DEST}",
          "xver": 0,
          "serverNames": [ "${SNI}" ],
          "privateKey": "${PRIVATE_KEY}",
          "shortIds": [ "${SHORT_ID}" ]
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [ "http", "tls", "quic" ]
      }
    }
  ],
  "outbounds": [
    { "protocol": "freedom", "tag": "direct" },
    { "protocol": "blackhole", "tag": "block" }
  ]
}
EOF

# ---------- 放行防火墙 ----------
if command -v ufw >/dev/null 2>&1; then
    ufw allow ${PORT}/tcp >/dev/null 2>&1 || true
fi
if command -v firewall-cmd >/dev/null 2>&1; then
    firewall-cmd --permanent --add-port=${PORT}/tcp >/dev/null 2>&1 || true
    firewall-cmd --reload >/dev/null 2>&1 || true
fi

# ---------- 启动服务 ----------
echo -e "${YELLOW}[5/5] 启动 Xray 服务...${NC}"
systemctl enable xray >/dev/null 2>&1
systemctl restart xray
sleep 2

if ! systemctl is-active --quiet xray; then
    echo -e "${RED}Xray 启动失败，请运行 'journalctl -u xray -e' 查看日志${NC}"
    exit 1
fi

# ---------- 获取公网 IP ----------
IP="$(curl -s4 https://api.ipify.org || curl -s4 ifconfig.me)"
[ -z "$IP" ] && IP="$(curl -s6 https://api64.ipify.org)"

# ---------- 生成 vless 分享链接 ----------
VLESS_LINK="vless://${UUID}@${IP}:${PORT}?encryption=none&flow=xtls-rprx-vision&security=reality&sni=${SNI}&fp=chrome&pbk=${PUBLIC_KEY}&sid=${SHORT_ID}&type=tcp&headerType=none#Reality-${IP}"

# ---------- 输出客户端信息 ----------
echo
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}   部署成功！以下是客户端连接信息          ${NC}"
echo -e "${GREEN}============================================${NC}"
echo -e " 地址 (IP)      : ${YELLOW}${IP}${NC}"
echo -e " 端口 (Port)    : ${YELLOW}${PORT}${NC}"
echo -e " UUID           : ${YELLOW}${UUID}${NC}"
echo -e " 流控 (Flow)    : ${YELLOW}xtls-rprx-vision${NC}"
echo -e " 传输 (Network) : ${YELLOW}tcp${NC}"
echo -e " 安全 (Security): ${YELLOW}reality${NC}"
echo -e " SNI            : ${YELLOW}${SNI}${NC}"
echo -e " 指纹 (FP)      : ${YELLOW}chrome${NC}"
echo -e " 公钥 (PublicKey): ${YELLOW}${PUBLIC_KEY}${NC}"
echo -e " ShortID        : ${YELLOW}${SHORT_ID}${NC}"
echo -e "${GREEN}--------------------------------------------${NC}"
echo -e " 私钥 (仅服务端用): ${BLUE}${PRIVATE_KEY}${NC}"
echo -e "${GREEN}--------------------------------------------${NC}"
echo -e " VLESS 分享链接 (可直接导入 v2rayN / NekoBox / Clash Meta):"
echo -e "${BLUE}${VLESS_LINK}${NC}"
echo -e "${GREEN}============================================${NC}"

# 保存一份信息到文件方便以后查看
cat > /usr/local/etc/xray/client-info.txt <<EOF
IP        : ${IP}
Port      : ${PORT}
UUID      : ${UUID}
Flow      : xtls-rprx-vision
Network   : tcp
Security  : reality
SNI       : ${SNI}
PublicKey : ${PUBLIC_KEY}
PrivateKey: ${PRIVATE_KEY}
ShortID   : ${SHORT_ID}

Share Link:
${VLESS_LINK}
EOF
echo -e "客户端信息已保存到: ${YELLOW}/usr/local/etc/xray/client-info.txt${NC}"

# ---------- 创建快捷查看命令 xray-info ----------
cat > /usr/local/bin/xray-info <<'SHORTCUT'
#!/bin/bash
INFO=/usr/local/etc/xray/client-info.txt
if [ -f "$INFO" ]; then
    echo "============================================"
    echo "   Xray 客户端连接信息 (cat $INFO)"
    echo "============================================"
    cat "$INFO"
    echo "============================================"
else
    echo "未找到 $INFO ，请先运行安装脚本。"
fi
SHORTCUT
chmod +x /usr/local/bin/xray-info

# ---------- 自动 cat 一次 ----------
echo
echo -e "${GREEN}>>> 自动执行 cat /usr/local/etc/xray/client-info.txt <<<${NC}"
cat /usr/local/etc/xray/client-info.txt
echo
echo -e "${YELLOW}以后想再次查看，只需在终端输入：${GREEN}xray-info${NC}"
