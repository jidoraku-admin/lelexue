#!/usr/bin/env python3
"""查已合并 PR 的分支在合并之后又被推了新提交（这些提交不在 main，会丢改动）。
用法：GITHUB_REPOSITORY=owner/repo python3 scripts/wbs/lost_commits.py [起始时间 ISO，默认 24 小时前]
输出：PR 号、分支、合并时 head、分支现 tip、之后新增提交数（非 main 同步提交）。只读。"""
import json, os, subprocess, sys, datetime

def gh(*a):
    return subprocess.run(["gh", "api", *a], capture_output=True, text=True).stdout

def main():
    repo = os.environ["GITHUB_REPOSITORY"]
    since = sys.argv[1] if len(sys.argv) > 1 else (
        datetime.datetime.utcnow() - datetime.timedelta(hours=24)).strftime("%Y-%m-%dT%H:%M:%SZ")
    found = 0
    for page in range(1, 6):
        prs = json.loads(gh(f"repos/{repo}/pulls?state=closed&sort=updated&direction=desc&per_page=100&page={page}") or "[]")
        for pr in prs:
            if not pr.get("merged_at") or pr["merged_at"] < since or pr["head"]["repo"]["full_name"] != repo:
                continue
            ref = json.loads(gh(f"repos/{repo}/git/ref/heads/{pr['head']['ref']}") or "{}")
            tip = (ref.get("object") or {}).get("sha")
            if not tip or tip == pr["head"]["sha"]:
                continue
            cmp = json.loads(gh(f"repos/{repo}/compare/{pr['head']['sha']}...{tip}") or "{}")
            real = [c for c in cmp.get("commits", []) if len(c.get("parents", [])) == 1]
            if real:
                found += 1
                print(f"#{pr['number']} {pr['head']['ref']} 合并后新增 {len(real)} 个提交：" +
                      "；".join(c["commit"]["message"].split("\n")[0][:50] for c in real[:3]))
    print(f"共 {found} 个合并后又有新提交的 PR（需核对是否已进 main，如 git diff <提交>^ <提交> | git apply --check）")

if __name__ == "__main__":
    main()
