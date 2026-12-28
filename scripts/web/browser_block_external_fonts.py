#!/usr/bin/env python3
"""在断开 gstatic.com / googleapis.com 的 Chromium 中打开 Web 产物并记录外部请求（S-56-c）。

用法：
  python3 scripts/web/browser_block_external_fonts.py <产物目录> <base-href> [截图目录]
例：
  python3 scripts/web/browser_block_external_fonts.py apps/chemistry/build/web /chemistry/ /tmp/shots

做法：本地起静态服务，把产物挂在 base-href 下；Playwright 拦截 gstatic.com、
googleapis.com（以及任何非本机域名）并记录；等首屏渲染后输出被拦截的请求。
任何外部请求退出码为 1。需要 `pip install playwright && playwright install chromium`。
"""
import functools
import os
import http.server
import socketserver
import sys
import threading
from pathlib import Path

BLOCKED = ("gstatic.com", "googleapis.com")


BTN_JS = (
    "[...document.querySelectorAll('flt-semantics[role=button]')]"
    ".map(e => e.innerText || e.getAttribute('aria-label') || '')"
)
CLICK_JS = (
    "l => [...document.querySelectorAll('flt-semantics[role=button]')]"
    ".find(e => (e.innerText || e.getAttribute('aria-label') || '') === l)?.click()"
)


def _enable_semantics(pg):
    """Flutter 画布没有 DOM，开启语义树后按钮才以 flt-semantics[role=button] 出现。"""
    pg.evaluate("document.querySelector('flt-semantics-placeholder')?.click()")
    pg.wait_for_timeout(1500)


def walk(pg, url, shots):
    """WALK=1：开启语义树，逐个点击首屏按钮进入下一屏，记录每屏按钮文字并截图。"""
    _enable_semantics(pg)
    labels = [x for x in pg.evaluate(BTN_JS) if x.strip()]
    print("首屏按钮:", labels)
    for i, label in enumerate(labels):
        pg.goto(url)
        pg.wait_for_timeout(6000)
        _enable_semantics(pg)
        # 语义节点要真实鼠标事件才会触发 Flutter 的点击，JS click() 不行。
        box = pg.locator("flt-semantics[role=button]", has_text=label.splitlines()[0]).first.bounding_box()
        if box:
            pg.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
        pg.wait_for_timeout(4000)
        inner = [x for x in pg.evaluate(BTN_JS) if x.strip()]
        print(f"进入「{label.splitlines()[0]}」后按钮:", inner[:8])
        # deep 参数（或 DEEP=1）：在学科页里按优先级再点两层进课页，并截图。
        if (os.environ.get("DEEP") or "deep" in sys.argv) and label.startswith(("英语", "数学", "语文", "物理", "化学")):
            for step in range(2):
                pick = next((x for k in ("继续学习", "第 1 节", "学 ", "第一单元") for x in inner if k in x), None)
                if not pick:
                    break
                b = pg.locator("flt-semantics[role=button]", has_text=pick.splitlines()[0]).first.bounding_box()
                if not b:
                    break
                pg.mouse.click(b["x"] + b["width"] / 2, b["y"] + b["height"] / 2)
                pg.wait_for_timeout(4000)
                inner = [x for x in pg.evaluate(BTN_JS) if x.strip()]
                print(f"  深入「{pick.splitlines()[0][:20]}」后按钮:", inner[:6])
                if shots:
                    pg.screenshot(path=str(shots / f"walk{i}_deep{step}.png"))
        if shots:
            shots.mkdir(parents=True, exist_ok=True)
            pg.screenshot(path=str(shots / f"walk{i}.png"))


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    root, base = Path(argv[1]).resolve(), argv[2]
    shots = Path(argv[3]) if len(argv) > 3 else None
    from playwright.sync_api import sync_playwright

    # 把产物挂到 base 下：建一个临时父目录的符号链接。
    import tempfile
    tmp = Path(tempfile.mkdtemp())
    link = tmp / base.strip("/") if base.strip("/") else tmp
    if base.strip("/"):
        link.symlink_to(root)
        serve_dir = tmp
    else:
        serve_dir = root
    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *a, **k):
            pass

    handler = functools.partial(Quiet, directory=str(serve_dir))
    srv = socketserver.TCPServer(("127.0.0.1", 0), handler)
    port = srv.server_address[1]
    threading.Thread(target=srv.serve_forever, daemon=True).start()

    external, failed = [], []
    with sync_playwright() as p:
        b = p.chromium.launch(args=["--use-gl=swiftshader", "--enable-unsafe-swiftshader"])
        pg = b.new_page(viewport={"width": 1000, "height": 700})

        def route(r):
            host = r.request.url.split("/")[2]
            if not host.startswith(("127.0.0.1", "localhost")):
                external.append(r.request.url)
                r.abort()
            else:
                r.continue_()

        pg.route("**/*", route)
        pg.on("requestfailed", lambda q: failed.append(q.url) if "127.0.0.1" in q.url else None)
        pg.goto(f"http://127.0.0.1:{port}{base}")
        pg.wait_for_timeout(15000)
        if shots:
            shots.mkdir(parents=True, exist_ok=True)
            pg.screenshot(path=str(shots / "home.png"))
        # 可选：环境变量 CLICKS="x,y;x,y" 依次点击画布坐标并逐步截图（Flutter 画布无 DOM 可选）。
        for i, xy in enumerate(filter(None, (argv[4] if len(argv) > 4 else "").split(";")), 1):
            x, y = (int(v) for v in xy.split(","))
            pg.mouse.move(x, y)
            pg.wait_for_timeout(300)
            pg.mouse.down()
            pg.wait_for_timeout(100)
            pg.mouse.up()
            pg.wait_for_timeout(4000)
            if shots:
                pg.screenshot(path=str(shots / f"click{i}.png"))
        if os.environ.get("WALK") or "walk" in argv[5:]:
            walk(pg, f"http://127.0.0.1:{port}{base}", shots)
        b.close()
    print("外部请求（已拦截）:", len(external))
    for u in sorted(set(external)):
        print("  ", u)
    print("本机请求失败:", failed)
    return 1 if external else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
