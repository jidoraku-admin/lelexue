# 讲解片播放地址签名（D-36）

接口：`GET /api/v1/films/signed-url?path=<清单相对路径>`（数据平台，`FilmUrlSigner`）。
- 200：`{"url":"<LELEXUE_FILM_PUBLIC_BASE>/<path>?exp=<秒>&sig=<签名>","expiresAt":<秒>}`
- 404：路径不在片子清单（含 `..`、绝对地址、非 mp4/vtt）
- 503：未配置密钥或域名

环境变量（只读环境，不进仓库、前端、日志）：

| 变量 | 默认 | 说明 |
|---|---|---|
| LELEXUE_FILM_SIGN_SECRET | 无 | 签名密钥，缺省返回 503 |
| LELEXUE_FILM_SIGN_TTL_SECONDS | 3600 | 有效期（秒） |
| LELEXUE_FILM_PUBLIC_BASE | 无 | films 域名，缺省返回 503 |
| LELEXUE_FILM_MANIFEST_DIR | docs/data | 清单目录，递归读 `*film-manifest.json`、`film_manifest.json` |

**签名拼法【待对齐】**：私有库说明（jidoraku03 提供不含密钥版本）未到位，当前占位为 `hex(HMAC-SHA256(secret, path + "\n" + exp))`。说明到位后只改 `FilmUrlSigner.signature` 并更新本文件与契约测试。

未做：部署密钥、更新测试网站（由总监和用户另行安排）。
