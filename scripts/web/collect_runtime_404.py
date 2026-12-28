#!/usr/bin/env python3
"""hub 网页构建运行时资源请求收集（S-81-h 要求①的 Playwright 部分）。

用法：collect_runtime_404.py [build/web 目录，默认 apps/hub/build/web]
做法：本地起静态服务；Playwright 打开 hub，开启语义树后依次点进五科入口及其下两层
按钮，记录每个页面触发的 /assets/ 请求及状态码，输出 404 清单（资源键、请求 URL、触发页面）。
存在非 200 的 /assets/ 请求退出码为 1。需要 `pip install playwright && playwright install chromium`。
云端槽未装浏览器，本脚本只在有浏览器的机器上运行；纯函数部分有单元测试。
"""
import functools
import http.server
import sys
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SUBJECT_LABELS = ("英语", "数学", "语文", "物理", "化学")
BTN_JS = (
    "[...document.querySelectorAll('flt-semantics[role=button]')]"
    ".map(e => e.innerText || e.getAttribute('aria-label') || '')"
)


def asset_key(url: str):
    """/assets/<键> → 资源键；非 /assets/ 请求返回 None。"""
    i = url.find("/assets/")
    return None if i < 0 else url[i + len("/assets/"):].split("?")[0]


def failures(records):
    """records: [(url, status, page)] → 404 清单 [(资源键, url, page, status)]。"""
    out = []
    for url, status, page in records:
        key = asset_key(url)
        if key is not None and status != 200:
            out.append((key, url, page, status))
    return out


def main():
    from playwright.sync_api import sync_playwright

    build = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "apps/hub/build/web")
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(build))
    handler.log_message = lambda *a: None
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    base = f"http://127.0.0.1:{srv.server_address[1]}/"
    records, page_name = [], ["hub 首屏"]
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page(viewport={"width": 360, "height": 640})
        pg.on("response", lambda r: records.append((r.url, r.status, page_name[0])))

        def labels():
            pg.evaluate("document.querySelector('flt-semantics-placeholder')?.click()")
            pg.wait_for_timeout(1500)
            return [x.splitlines()[0] for x in pg.evaluate(BTN_JS) if x.strip()]

        def click(label):
            box = pg.locator("flt-semantics[role=button]", has_text=label).first.bounding_box()
            if box:
                pg.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
            pg.wait_for_timeout(3000)

        for subject in SUBJECT_LABELS:
            pg.goto(base)
            pg.wait_for_timeout(6000)
            page_name[0] = "hub 首屏"
            entry = next((x for x in labels() if x.startswith(subject)), None)
            if not entry:
                print(f"未找到入口：{subject}")
                continue
            trail = [entry]
            click(entry)
            for _ in range(2):
                page_name[0] = " > ".join(trail)
                inner = labels()
                pick = next(
                    (x for k in ("继续学习", "第 1 节", "学", "练", "闯", "第一单元") for x in inner if x.startswith(k)),
                    None,
                )
                if not pick:
                    break
                trail.append(pick)
                click(pick)
            page_name[0] = " > ".join(trail)
            pg.wait_for_timeout(2000)
        b.close()
    bad = failures(records)
    print(f"共记录 {sum(1 for r in records if asset_key(r[0]) is not None)} 个 /assets/ 运行时请求")
    for key, url, page, status in bad:
        print(f"404清单 资源键={key} 请求URL={url} 状态={status} 触发={page}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
