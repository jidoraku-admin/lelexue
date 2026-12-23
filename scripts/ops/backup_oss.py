#!/usr/bin/env python3
"""备份文件与 OSS 私有桶的交互（WBS S-68-e）。由 backup_db.sh 调用，只用标准库。

子命令：put 文件 键 | get 键 文件 | lifecycle-xml 前缀 天数 | put-lifecycle 前缀 天数
密钥只读环境变量 OSS_ACCESS_KEY_ID、OSS_ACCESS_KEY_SECRET、OSS_BUCKET、OSS_ENDPOINT；
不接受命令行密钥，不打印密钥，异常只打印类型。
"""
import base64
import hashlib
import hmac
import os
import sys
import urllib.request
from email.utils import formatdate
from pathlib import Path

ENV_KEYS = ("OSS_ACCESS_KEY_ID", "OSS_ACCESS_KEY_SECRET", "OSS_BUCKET", "OSS_ENDPOINT")


def lifecycle_xml(prefix: str, days: int) -> str:
    rid = "expire-" + (prefix.strip("/").replace("/", "-") or "all")
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<LifecycleConfiguration><Rule><ID>%s</ID>'
            '<Prefix>%s</Prefix><Status>Enabled</Status><Expiration><Days>%d</Days></Expiration>'
            '</Rule></LifecycleConfiguration>\n' % (rid, prefix, days))


def _request(env, verb, key, sub="", body=None, ctype="", opener=urllib.request.urlopen):
    date = formatdate(usegmt=True)
    headers = {"Date": date}
    if ctype:
        headers["Content-Type"] = ctype
    md5 = ""
    if body is not None:
        md5 = base64.b64encode(hashlib.md5(body).digest()).decode()  # 校验上传完整性
        headers["Content-MD5"] = md5
    to_sign = "%s\n%s\n%s\n%s\n/%s/%s%s" % (verb, md5, ctype, date, env["OSS_BUCKET"], key, sub)
    sig = base64.b64encode(hmac.new(env["OSS_ACCESS_KEY_SECRET"].encode(), to_sign.encode(), hashlib.sha1).digest()).decode()
    headers["Authorization"] = "OSS %s:%s" % (env["OSS_ACCESS_KEY_ID"], sig)
    req = urllib.request.Request("https://%s.%s/%s%s" % (env["OSS_BUCKET"], env["OSS_ENDPOINT"], key, sub),
                                 data=body, method=verb, headers=headers)
    return opener(req, timeout=600)


def main(argv=None, env=None, opener=urllib.request.urlopen) -> int:
    argv = sys.argv[1:] if argv is None else argv
    env = os.environ if env is None else env
    if not argv:
        print(__doc__)
        return 1
    cmd = argv[0]
    if cmd == "lifecycle-xml":
        print(lifecycle_xml(argv[1], int(argv[2])), end="")
        return 0
    missing = [k for k in ENV_KEYS if not env.get(k)]
    if missing:
        print("缺少环境变量：" + "、".join(missing), file=sys.stderr)
        return 1
    try:
        if cmd == "put":
            with _request(env, "PUT", argv[2], body=Path(argv[1]).read_bytes(), ctype="application/gzip", opener=opener) as r:
                print("上传完成 %s（HTTP %d）" % (argv[2], r.status))
        elif cmd == "get":
            with _request(env, "GET", argv[1], opener=opener) as r:
                Path(argv[2]).write_bytes(r.read())
            print("下载完成 %s" % argv[1])
        elif cmd == "put-lifecycle":
            body = lifecycle_xml(argv[1], int(argv[2])).encode()
            with _request(env, "PUT", "", sub="?lifecycle", body=body, ctype="application/xml", opener=opener) as r:
                print("生命周期规则已设置（HTTP %d）" % r.status)
        else:
            print("未知子命令 " + cmd, file=sys.stderr)
            return 1
    except Exception as e:  # 只打印类型，避免泄露带密钥的请求信息
        print("OSS 操作失败：%s" % type(e).__name__, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
