# 觉醒系统语音包生成指南

App 内的 `SensoryEngine` 会自动按 `<人格>_<事件>.m4a` 的命名优先播放打包音频（如 `royal_levelup.m4a`），未找到对应文件时自动降级为 iOS 系统离线语音。

## 1. 推荐方式：Azure Neural TTS（每月 50 万字符免费 + 可商用）

1. 在 Azure 门户免费创建一个 **Speech（语音服务）F0 免费层** 资源，拿到 `KEY` 和 `REGION`（如 `eastasia`）。
2. 运行一键生成脚本，生成全部 **4 套人格 × 12 句 = 48 条 `.m4a`**（总计不到 800 字，完全免费，压缩后仅约 2~3 MB）：
   ```bash
   export AZURE_SPEECH_KEY="你的Key"
   export AZURE_SPEECH_REGION="eastasia"
   python3 scripts/generate_voice_packs.py
   ```
3. 把生成的 `System/VoicePacks` 文件夹拖进 Xcode 的 `System` Target（勾选 **Create folder references** 和 **Add to targets: System**）即可立即生效，零改代码。

## 2. 本地离线试跑（无需 Key）

```bash
python3 scripts/generate_voice_packs.py --local-preview
```
