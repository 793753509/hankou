#!/usr/bin/env python3
"""Local iPhone checks for Hankou 0.7.3 (13). No signing or installation.

python3 tools/phone_qa.py start smoke
python3 tools/phone_qa.py status smoke
python3 tools/phone_qa.py fetch smoke
python3 tools/phone_qa.py audit smoke    # offline, last download
Use the installer's --install-only option before the first smoke test.
Repeat for upgrade, record, resume, city and soak. Fetch record before resume.
Do not use the phone while driving the game. Status 3 means still running.
"""
import argparse
import csv
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

BUILD = Path(__file__).resolve().parents[1] / "build"
BASE = BUILD / "0.7.3/phone/qa"
BUNDLE = "com.xmlli.hankouNight"
DEVICE = "iPhone17,2"
REMOTE = "Documents/hankou-field/"
MODES = ("smoke", "upgrade", "record", "resume", "city", "soak")
VIDEOS = ("record", "resume", "city")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def ctl(*args, tail=(), timeout=25):
    # Keep identifiers, device names, command lines and app paths out of stdout.
    result = subprocess.run(
        ["xcrun", "devicectl", *map(str, args), "--timeout", str(timeout),
         "--json-output", "-", *tail], capture_output=True, timeout=timeout+10,
        env=dict(os.environ, DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"))
    require(result.returncode == 0,
            "设备命令失败，请检查手机连接、解锁状态和测试文件。")
    reply = json.loads(result.stdout)
    require("error" not in reply, "设备操作未完成。")
    return reply.get("result", {})


def paired(devices):
    return [d["hardwareProperties"]["udid"] for d in devices
            if d["hardwareProperties"].get("productType") == DEVICE
            and d["connectionProperties"].get("pairingState") == "paired"]


def phone():
    previous = paired(load(BUILD / "phase2/phone/devices.json")["result"]["devices"])
    require(len(previous) == 1 and previous[0] in paired(ctl("list", "devices")["devices"]),
            "未找到上次试玩的 iPhone 16 Pro Max。")
    target = previous[0]
    apps = ctl("device", "info", "apps", "--device", target, "--bundle-id", BUNDLE)["apps"]
    require(any((app["bundleIdentifier"], app["version"], app["bundleVersion"]) ==
                (BUNDLE, "0.7.3", "13") for app in apps), "请先核对已安装的游戏版本。")
    return target


def transfer(target, local, upload=False):
    target_path = REMOTE + local.name
    require(not upload or local.name == "upgrade.save", "只允许传入升级测试副本。")
    src, dst = (local, target_path) if upload else (target_path, local)
    ctl("device", "copy", "to" if upload else "from", "--device", target,
        "--domain-type", "appDataContainer", "--domain-identifier", BUNDLE,
        "--source", src, "--destination", dst, timeout=120 if local.suffix==".mjpg" else 25)


def checkpoint_listing(target):
    return ctl("device", "info", "files", "--device", target,
               "--domain-type", "appDataContainer", "--domain-identifier", BUNDLE,
               "--subdirectory", REMOTE, "--no-recurse", "--search", "after.save")


def latest(mode):
    files = list(BASE.glob(mode+"-*/run.json"))
    require(files, "缺少本机启动记录。")
    return max(files, key=lambda f: f.stat().st_mtime_ns).parent


def confirm_checkpoint(record, current):
    if record.read_bytes() == current.read_bytes():
        return
    # iOS backgrounding saves again even if the game is already paused.
    # Allow only a newer generation with byte-identical gameplay state.
    script = BUILD.parent / "tests/qa_checkpoint.gd"
    check = subprocess.run([BUILD.parent / "tools/godot", "--headless", "--log-file",
                            current.parent / "checkpoint.log", "--script", script, "--",
                            record, current], capture_output=True, timeout=30)
    require(check.returncode == 0 and b"SAME_PAUSED_WORLD" in check.stdout,
            "重启前的存档与上次记录不同，已停止。")
    print("后台再次保存，已核对角色和世界数据未变。")


def launch(mode):
    target = phone()
    running = ctl("device", "info", "processes", "--device", target,
                  "--search", "Hankou")["runningProcesses"]
    active = [p["processIdentifier"] for p in running
              if p.get("executable", "").endswith("/Hankou.app/Hankou")]
    replace = ()
    if active:
        # Never terminate an ordinary play session or interrupt another test.
        require(any(BASE.glob("*-*/run.json")), "普通游戏正在运行，未中断当前进度。")
        run = latest("*")
        previous = load(run / "run.json")
        require(active == [previous["pid"]] and (run / "summary.json").is_file()
                and 0 <= time.time()-previous["started"] < 7200,
                "游戏正在运行，请保存后关闭，或先下载上一轮验收结果。")
        replace = ("--terminate-existing",)
    out = Path(tempfile.mkdtemp(prefix=mode+"-", dir=BASE))
    if mode == "record":
        (out/"before.json").write_text(json.dumps(checkpoint_listing(target)))
    if mode == "upgrade":
        # Use the repository's previous-release fixture, never a user save.
        fixture = BUILD.parent / "tests/fixtures/legacy.save"
        require(fixture.is_file() and not fixture.is_symlink() and 0 < fixture.stat().st_size < 8388608,
                "找不到 0.2.0 测试存档副本。")
        old = out / "upgrade.save"
        old.write_bytes(fixture.read_bytes())
        transfer(target, old, upload=True)
    elif mode == "resume":
        record = latest("record")
        require(load(record / "summary.json")["passed"], "请先完成并下载 record。")
        transfer(target, out / "after.save")
        confirm_checkpoint(record / "after.save", out / "after.save")
    started = time.time()
    result = ctl("device", "process", "launch", "--device", target, *replace,
                 tail=(BUNDLE, "--", "--", "--hankou-qa="+mode))
    run = {"mode": mode, "pid": result["process"]["processIdentifier"], "started": started}
    (out / "run.json").write_text(json.dumps(run))
    print("已请求隔离运行", mode, "，请用 status 查询。")


def events(path, run):
    data = path.read_bytes()
    rows = [json.loads(line) for line in data.split(b"\n")[:-1] if line]
    require(rows and rows[0]["event"] == "start" and rows[0]["mode"] == run["mode"]
            and rows[0]["system"].lower() == "ios" and rows[0]["render"] != "headless",
            "记录不属于该模式的 iPhone 运行。")
    stamp = rows[0]["unix"]
    require(run["started"] <= stamp <= run["started"]+60, "记录已过期，或手机与 Mac 时钟不同步。")
    return rows


def audit(out, mode):
    log = events(out / (mode+".jsonl"), load(out / "run.json"))
    end, = [e for e in log if e["event"]=="done"]
    receipt = load(out / (mode+"-done.txt"))
    require(receipt["mode"] == mode and all(end[k]==v for k,v in receipt.items()), "完成记录不匹配。")
    checks = [e for e in log if e["event"]=="check"]
    samples = [e for e in log if e["event"]=="second"]
    frames = [e["frames"] for e in samples]
    fast = sum(n>=30 for n in frames)
    require(len(checks)==end["checks"]>0 and sum(not e["ok"] for e in checks)==end["failures"]
            and [e["second"] for e in samples]==list(range(1,end["seconds"]+1))
            and fast==end["samples_at_30"], "动作检查或帧率记录不完整。")
    with (out / (mode+"-native.csv")).open() as src:
        title = src.readline().strip()
        require(title.startswith("# "+DEVICE+" iOS ") and title.endswith(" 0.7.3 (13)"),
                "原生采样的机型或构建号不匹配。")
        native = list(csv.DictReader(src))
    require(native and all(None not in r.values() for r in native), "原生记录为空或未写完。")
    times = [float(row["unix_time"]) for row in native]
    heat = [int(row["thermal_state"]) for row in native]
    peak = max(int(row["peak_rss_B"]) for row in native)
    footprint = max(int(row["phys_footprint_B"]) for row in native)
    start = log[0]["unix"]
    require(start-20 <= times[0] <= start+5 and times[-1] >= start+end["seconds"]-3
            and all(0 < b-a < 5 for a,b in zip(times,times[1:]))
            and all(0<=n<=3 for n in heat) and min(peak,footprint)>0,
            "内存、温度状态或采样时间不完整。")
    if mode in VIDEOS:
        pictures = [e for e in log if e["event"]=="picture"]
        require(len(pictures)==end["pictures"]>0 and
                pictures[-1]["at"]==(out/(mode+".mjpg")).stat().st_size, "录像长度不匹配。")
    passed = end["failures"]==0
    if mode=="record" and passed:
        routes={e["route"] for e in checks}
        passed=({"rear", "window", "stairs-rear", "stairs-rear-repeat", "melee",
                 "pistol", "food", "first-night", "furnish", "second-floor"} <= routes
                and any(e["what"]=="isolated relaunch checkpoint" for e in checks)
                and load(out/"before.json")!=load(out/"after.json")
                and (out/"after.save").is_file() and (out/"after.save").stat().st_size>12)
    if mode=="soak":
        first_game=next((e["ms"] for e in log if e["event"]=="new_game"),None)
        uninterrupted=first_game is not None and not any(
            e.get("inactive") or e.get("paused") for e in log
            if e["event"] in ("second","lifecycle") and first_game<=e["ms"]<=end["ms"])
        passed &= (end["ms"]>=1200000 and len(frames)>=1200 and end["pauses"]==0
                   and uninterrupted
                   and fast>=.95*len(frames) and len(times)>=.95*len(frames)
                   and any(e["event"]=="pursuit" for e in log)
                   and {e["zone"] for e in log if e["event"]=="district"}=={0,1,2})
    summary = dict(mode=mode, passed=passed, checks=len(checks), failures=end["failures"],
                   seconds=len(frames), seconds_at_30=fast, fps_min=min(frames,default=None),
                   peak_rss_MiB=round(peak/1048576,1), footprint_MiB=round(footprint/1048576,1),
                   thermal_start=heat[0], thermal_max=max(heat), thermal_end=heat[-1])
    if samples:
        slow = max(samples,key=lambda s:s["max_ms"])
        summary.update(worst_ms=slow["max_ms"], worst_second=slow["second"], route=slow["slow_route"])
    return summary


def main():
    cli = argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    cli.add_argument("command", choices=("start","status","fetch","audit"))
    cli.add_argument("mode", choices=MODES)
    args = cli.parse_args()
    mode = args.mode
    os.umask(0o077)
    BASE.mkdir(parents=True, exist_ok=True)
    if args.command=="start":
        launch(mode)
        return 0
    out = latest(mode)
    if args.command=="audit":
        summary = audit(out,mode)
    else:
        target = phone()
        with tempfile.TemporaryDirectory(dir=out) as d:
            tmp = Path(d)
            log = tmp / (mode+".jsonl")
            transfer(target,log)
            rows = events(log, load(out / "run.json"))
            last = rows[-1]
            if not any(row["event"]=="done" for row in rows):
                print(mode,"尚无结束记录，最后进度",last["ms"]//1000,"秒")
                return 3
            if args.command=="status":
                print(mode,"已结束，可使用 fetch 下载并验证。")
                return 0
            # A failed run can finish before creating the relaunch checkpoint.
            # Preserve its own trace, never fetch an earlier run's after.save.
            (out/"observed.jsonl").write_bytes(log.read_bytes())
            names = [mode+"-done.txt",mode+"-native.csv"]
            if mode in VIDEOS:names.append(mode+".mjpg")
            if mode=="record" and any(e["event"]=="done" and e["failures"]==0 for e in rows) and any(
                    e.get("what")=="isolated relaunch checkpoint" and e.get("ok") for e in rows):
                (tmp/"before.json").write_bytes((out/"before.json").read_bytes())
                (tmp/"after.json").write_text(json.dumps(checkpoint_listing(target)))
                names.append("after.save")
            for name in names:transfer(target,tmp/name)
            (tmp / "run.json").write_bytes((out / "run.json").read_bytes())
            summary = audit(tmp,mode)
            for item in tmp.iterdir():
                if item.name!="run.json":item.replace(out/item.name)
        (out / "summary.json").write_text(json.dumps(summary,indent=2)+"\n")
    print(json.dumps(summary,ensure_ascii=False))
    print("证据目录",out.relative_to(BUILD.parent))
    return 0 if summary["passed"] else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except ValueError as err:
        sys.exit(str(err) if type(err) is ValueError and not str(err).isascii() else "记录格式不正确。")
    except (KeyError,TypeError,OSError,IndexError,subprocess.SubprocessError):
        sys.exit("无法核对设备或记录，请检查 Xcode、连接和本机启动记录。")
