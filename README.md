# NetNode

适用于使用 systemd 的 Linux x86_64（AMD64）服务器。请以 root 身份在交互式终端运行安装和管理命令。安装需要 Bash、curl、flock、awk 和 sha256sum。

## 一键安装

```bash
curl -fsSL https://raw.githubusercontent.com/oceanworldclient/NetNodeScript/main/install.sh | bash
```

首次安装时依次输入以下信息。

1. **面板地址**，例如 `https://panel.example.com`，无需添加 API 路径。
2. **API 密钥**，输入时不会回显。请勿将密钥或配置文件提交到公开仓库。
3. **节点编号**，单节点填 `12`，多节点填 `12,13,14`，使用英文逗号分隔，不加空格。

安装脚本会校验下载文件、创建服务用户并启用开机自启。已有配置会保留。安装完成后运行 `netnode status` 查看各节点状态。若节点未正常运行，执行 `netnode log` 查看日志。

## 常用管理命令

| 命令 | 用途 |
| --- | --- |
| `netnode status` | 查看服务及节点状态 |
| `netnode log` | 实时查看日志，按 Ctrl+C 退出 |
| `netnode start` | 启动服务 |
| `netnode stop` | 停止服务 |
| `netnode restart` | 重启服务 |
| `netnode check` | 检查本地配置格式 |
| `netnode version` | 查看 NetNode 和 Xray 版本 |
| `netnode update` | 从 main 分支更新并重启服务 |
| `netnode rollback` | 恢复上次更新前备份的程序并重启 |
| `netnode geo status` | 查看 Geo 数据状态 |
| `netnode geo update` | 更新 Geo 数据 |
| `netnode uninstall` | 卸载服务和程序，保留配置及待补报数据 |

## 配置与数据

- 节点配置保存在 `/etc/net-node/config.json`。修改后可用 `netnode check` 检查格式，再用 `netnode status` 确认运行状态。
- 运行状态和待补报流量保存在 `/var/lib/net-node/`。迁移或重装前请先确认流量已补报。
