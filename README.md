# sync-skills

自动将 `agent-skills` 目录下的 skill 文件夹以符号链接 (symlink) 的方式同步到多个 AI agent 的 skills 目录。

## 功能

- **一次性同步** (`-Sync`): 扫描源目录，为缺失的 skill 创建符号链接
- **后台监听** (默认): 使用 FileSystemWatcher 实时监听新增文件夹，自动创建符号链接
- **多目标**: 同时同步到 `.copilot/skills` 和 `.claude/skills`
- **安全**: 不覆盖已存在的本地文件夹或符号链接

## 使用方式

### 一次性同步

```powershell
powershell -NoProfile -File sync-skills/sync-skills.ps1 -Sync
```

### 后台监听

```powershell
# 前台运行（可看到日志）
powershell -NoProfile -File sync-skills/sync-skills.ps1

# 隐藏窗口后台运行
powershell -NoProfile -WindowStyle Hidden -File sync-skills/sync-skills.ps1
```

### 自定义路径

```powershell
powershell -File sync-skills/sync-skills.ps1 -Sync `
    -SourceDir "D:\my-skills" `
    -TargetDirs @("$env:USERPROFILE\.copilot\skills", "$env:USERPROFILE\.claude\skills")
```

## 默认路径

| 参数 | 默认值 |
|------|--------|
| SourceDir | `%USERPROFILE%\agent-skills` |
| TargetDirs | `%USERPROFILE%\.copilot\skills`, `%USERPROFILE%\.claude\skills` |

## 前提条件

- Windows 10+ 并开启**开发者模式**（或管理员权限）
- PowerShell 5.1+

## 工作原理

1. 扫描 `SourceDir` 下所有子文件夹（忽略 `.` 开头的目录）
2. 对每个 `TargetDir`，检查是否已存在同名文件夹或符号链接
3. 不存在 → 使用 `mklink /D` 创建目录符号链接
4. 已存在 → 跳过（不会覆盖本地独有的 skill）
