# xray-reality

一键在 VPS 上部署 **Xray VLESS + Reality + Vision** 的 Shell 脚本。
自动生成 UUID / Reality 公私钥 / ShortID，安装完成后直接返回客户端连接信息和 `vless://` 分享链接。

> 默认端口 **8443**，默认伪装域名 `www.microsoft.com`。

---

## 特性

- 一行命令安装，无需任何手动配置
- 自动安装/更新官方 [Xray-core](https://github.com/XTLS/Xray-core)
- 随机生成 UUID、Reality 密钥对、ShortID
- 自动放行防火墙端口（ufw / firewalld）
- 安装完自动打印客户端信息并生成 `vless://` 分享链接
- 内置快捷命令 `xray-info`，随时查看连接信息

---

## 系统要求

- Debian 10+ / Ubuntu 18+ / CentOS 7+
- root 权限
- 一台能访问 GitHub 的 VPS

---

## 一键安装

```bash
bash <(curl -sL https://raw.githubusercontent.com/quanxquan/xray-reality/main/xray-reality-install.sh)
```

### 自定义端口 / 伪装域名

```bash
PORT=443 SNI=www.cloudflare.com bash <(curl -sL https://raw.githubusercontent.com/quanxquan/xray-reality/main/xray-reality-install.sh)
```

### 国内 VPS 加速（jsDelivr CDN）

```bash
bash <(curl -sL https://cdn.jsdelivr.net/gh/quanxquan/xray-reality@main/xray-reality-install.sh)
```

### 先下载再执行（可审代码）

```bash
curl -O https://raw.githubusercontent.com/quanxquan/xray-reality/main/xray-reality-install.sh
chmod +x xray-reality-install.sh
sudo bash xray-reality-install.sh
```

---

## 可配置环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `PORT` | `8443` | Xray 监听端口 |
| `SNI` | `www.microsoft.com` | Reality 伪装域名 (serverNames) |
| `DEST` | `${SNI}:443` | Reality 回落目标 |

示例：

```bash
PORT=2096 SNI=www.apple.com bash <(curl -sL https://raw.githubusercontent.com/quanxquan/xray-reality/main/xray-reality-install.sh)
```

---

## 安装后输出

脚本执行完毕会自动打印以下信息，并保存到 `/usr/local/etc/xray/client-info.txt`：

```
IP        : x.x.x.x
Port      : 8443
UUID      : xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
Flow      : xtls-rprx-vision
Network   : tcp
Security  : reality
SNI       : www.microsoft.com
PublicKey : xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
ShortID   : xxxxxxxxxxxxxxxx

Share Link:
vless://...
```

---

## 常用命令

```bash
xray-info                      # 快速查看客户端连接信息
systemctl status xray          # 查看服务状态
systemctl restart xray         # 重启服务
systemctl stop xray            # 停止服务
journalctl -u xray -e          # 查看最近日志
cat /usr/local/etc/xray/config.json   # 查看完整配置
```

---

## 客户端推荐

- **Windows / macOS**: [v2rayN](https://github.com/2dust/v2rayN) / [NekoRay](https://github.com/MatsuriDayo/nekoray)
- **Android**: [v2rayNG](https://github.com/2dust/v2rayNG) / [NekoBox](https://github.com/MatsuriDayo/NekoBoxForAndroid)
- **iOS**: Shadowrocket / Streisand
- **通用**: [Clash Meta / Mihomo](https://github.com/MetaCubeX/mihomo)

直接复制输出的 `vless://` 链接导入即可。

---

## 卸载

```bash
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ remove --purge
rm -f /usr/local/bin/xray-info
```

---

## License

[Apache-2.0](./LICENSE)
