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
import http.server
import socketserver
import sys
import threading
from pathlib import Path

BLOCKED = ("gstatic.com", "googleapis.com")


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
        b.close()
    print("外部请求（已拦截）:", len(external))
    for u in sorted(set(external)):
        print("  ", u)
    print("本机请求失败:", failed)
    return 1 if external else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
