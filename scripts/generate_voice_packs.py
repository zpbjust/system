#!/usr/bin/env python3
"""
Awakening System — 4-Persona Studio Voice Pack Generator (48 .m4a clips)

Usage:
  1) Recommended (Azure Neural TTS — 500,000 free chars/month, commercial-ready):
     export AZURE_SPEECH_KEY="your_key"
     export AZURE_SPEECH_REGION="eastasia"
     python3 scripts/generate_voice_packs.py

  2) Local macOS quick preview (no API key needed):
     python3 scripts/generate_voice_packs.py --local-preview

Outputs 48 lightweight .m4a files into:
  System/VoicePacks/<persona>_<clipKey>.m4a

Then drag `System/VoicePacks` into Xcode (Copy Bundle Resources / Create folder references)
and SensoryEngine will automatically play them with zero code changes!
"""

import argparse
import os
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

OUTPUT_DIR = Path(__file__).resolve().parent.parent / "System" / "VoicePacks"

AZURE_VOICES = {
    "calm":    {"voice": "zh-CN-YunxiNeural",     "style": "calm",          "rate": "0%",   "pitch": "-2%"},
    "royal":   {"voice": "zh-CN-XiaomoNeural",    "style": "calm",          "rate": "-4%",  "pitch": "-5%"},
    "partner": {"voice": "zh-CN-YunyangNeural",   "style": "cheerful",      "rate": "+6%",  "pitch": "+4%"},
    "strict":  {"voice": "zh-CN-XiaoxiaoNeural",  "style": "disgruntled",   "rate": "+4%",  "pitch": "+1%"},
}

MACOS_PREVIEW_VOICES = {
    "calm":    {"voice": "Tingting", "rate": "185"},
    "royal":   {"voice": "Meijia",   "rate": "175"},
    "partner": {"voice": "Sinji",    "rate": "205"},
    "strict":  {"voice": "Tingting", "rate": "210"},
}

SCRIPTS = {
    "calm": {
        "prologue_0":  "正在检索现实频段。",
        "prologue_1":  "在日复一日的惯性里，检测到一道尚未熄灭的微弱意志。",
        "prologue_3":  "适配度百分之九十九点八。觉醒系统已锁定唯一宿主。",
        "prologue_4":  "从此刻起，你在现实世界迈出的每一步，都将化作可量化的成长。",
        "bind_done":   "神经连接稳定。首批每日协议已下达，等待宿主接取。",
        "accept":      "任务已接取。去现实世界完成目标，系统等待你的归来。",
        "complete":    "叮，任务完成，属性与奖励已到账。",
        "levelup":     "检测到能量突破。恭喜宿主，晋升新阶段。",
        "all_clear":   "今日每日协议全部达成，全勤额外奖励已发放。",
        "timer_done":  "专注倒计时归零，宿主可以提交本次协议了。",
        "redeem":      "积分已核销，现实奖励发放成功，宿主请安心享用。",
        "pro_preview": "检测到高阶权限信号。冷静系统声线已就绪。",
    },
    "royal": {
        "prologue_0":  "频段检索中。让我看看，是谁惊动了沉睡的终端。",
        "prologue_1":  "在平庸的人群里，你身上倒还残存着一丝难得的意志。",
        "prologue_3":  "适配度百分之九十九点八。很好，从现在起，你归觉醒系统管辖。",
        "prologue_4":  "别让我失望。你在现实迈出的每一步，我都会亲自记录。",
        "bind_done":   "连接稳固。首批协议已经摆在你面前了，开始行动吧，宿主。",
        "accept":      "既然接下了，就别半途而废。我在这里等你凯旋。",
        "complete":    "不错，勉强达到了我的预期。奖励已经打入你的档案。",
        "levelup":     "哦？能量跃迁了。看来你比我想象的更有潜力，继续保持。",
        "all_clear":   "今日协议全部清空。干得漂亮，今晚允许你稍微松一口气。",
        "timer_done":  "时间到了。抬起头来，把你的成果提交给系统吧。",
        "redeem":      "积分已扣除。这是你应得的犒劳，安心去享受吧。",
        "pro_preview": "高阶权限已确认。高冷御姐声线上线，别想在我眼皮底下偷懒。",
    },
    "partner": {
        "prologue_0":  "信号搜索中！正在寻找真正的破局者！",
        "prologue_1":  "找到了！这股不甘平庸的意志，绝对不会错！",
        "prologue_3":  "适配度百分之九十九点八！觉醒系统正式与你绑定！",
        "prologue_4":  "从今天起我们并肩作战，把现实里的每一次行动变成升级的燃料！",
        "bind_done":   "连接满格！首批每日协议已经就位，冲吧，宿主！",
        "accept":      "太棒了！协议已锁定，去现实世界拿下它！",
        "complete":    "干得漂亮！又拿下一项，我们的属性正在飙升！",
        "levelup":     "太燃了！等级突破！你正在肉眼可见地变强！",
        "all_clear":   "今日协议全清！全勤奖励到手，今天你就是最强宿主！",
        "timer_done":  "时间到！这段专注太稳了，快点击提交领取奖励吧！",
        "redeem":      "兑换成功！努力赚来的奖励最香了，尽情享受吧！",
        "pro_preview": "热血伙伴声线已上线！不管多难的协议，我都陪你一起打穿！",
    },
    "strict": {
        "prologue_0":  "频段扫描中。希望这次别又绑定一个三分钟热度的家伙。",
        "prologue_1":  "行吧，至少你还算有点想改变现状的觉悟。",
        "prologue_3":  "适配度百分之九十九点八。觉醒系统已强制接管你的自律。",
        "prologue_4":  "少说漂亮话，从现在开始，用现实行动换你的经验值。",
        "bind_done":   "协议已经发下来了，别盯着屏幕发呆，赶紧接取干活。",
        "accept":      "接了就给我做完，别等下又找借口拖到明天。",
        "complete":    "总算做完了。奖励给你记上了，下一项别磨蹭。",
        "levelup":     "嗯，升了一级。别飘，离真正的掌控者还远着呢。",
        "all_clear":   "今天居然全部完成了？行，算你有点长进，全勤奖励拿去。",
        "timer_done":  "倒计时结束了。没摸鱼的话，就赶紧点提交吧。",
        "redeem":      "积分扣完了。这是你自己赚来的娱乐时间，玩完记得回来。",
        "pro_preview": "毒舌督促官已接管终端。不想被我念叨，就乖乖把任务清空。",
    },
}


def synth_azure(persona: str, key: str, text: str, out_m4a: Path, api_key: str, region: str) -> None:
    cfg = AZURE_VOICES[persona]
    ssml = f"""<speak version='1.0' xml:lang='zh-CN' xmlns:mstts='https://www.w3.org/2001/mstts'>
  <voice name='{cfg["voice"]}'>
    <mstts:express-as style='{cfg["style"]}'>
      <prosody rate='{cfg["rate"]}' pitch='{cfg["pitch"]}'>{escape(text)}</prosody>
    </mstts:express-as>
  </voice>
</speak>""".encode("utf-8")

    url = f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1"
    req = urllib.request.Request(
        url,
        data=ssml,
        headers={
            "Ocp-Apim-Subscription-Key": api_key,
            "Content-Type": "application/ssml+xml",
            "X-Microsoft-OutputFormat": "audio-24khz-48kbitrate-mono-mp3",
            "User-Agent": "AwakeningVoicePackBuilder",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        mp3_bytes = resp.read()

    with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as tmp:
        tmp.write(mp3_bytes)
        tmp_path = Path(tmp.name)
    try:
        subprocess.run(
            ["afconvert", "-f", "m4af", "-d", "aac", "-b", "48000", str(tmp_path), str(out_m4a)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    finally:
        tmp_path.unlink(missing_ok=True)


def synth_local(persona: str, text: str, out_m4a: Path) -> None:
    cfg = MACOS_PREVIEW_VOICES[persona]
    with tempfile.NamedTemporaryFile(suffix=".aiff", delete=False) as tmp:
        tmp_path = Path(tmp.name)
    try:
        subprocess.run(
            ["say", "-v", cfg["voice"], "-r", cfg["rate"], "-o", str(tmp_path), text],
            check=True,
        )
        subprocess.run(
            ["afconvert", "-f", "m4af", "-d", "aac", "-b", "48000", str(tmp_path), str(out_m4a)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    finally:
        tmp_path.unlink(missing_ok=True)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate 48 Awakening System voice pack .m4a files.")
    parser.add_argument("--local-preview", action="store_true", help="Use macOS `say` for offline preview generation.")
    args = parser.parse_args()

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    api_key = os.environ.get("AZURE_SPEECH_KEY", "").strip()
    region = os.environ.get("AZURE_SPEECH_REGION", "eastasia").strip()

    if not args.local_preview and not api_key:
        print("Missing AZURE_SPEECH_KEY. Set AZURE_SPEECH_KEY & AZURE_SPEECH_REGION, or pass --local-preview.", file=sys.stderr)
        return 1

    total = sum(len(v) for v in SCRIPTS.values())
    done = 0
    for persona, clips in SCRIPTS.items():
        for key, text in clips.items():
            out_file = OUTPUT_DIR / f"{persona}_{key}.m4a"
            if args.local_preview:
                synth_local(persona, text, out_file)
            else:
                synth_azure(persona, key, text, out_file, api_key, region)
            done += 1
            print(f"[{done:02d}/{total}] {out_file.name}")

    print(f"\nDone! Generated {total} clips in {OUTPUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
