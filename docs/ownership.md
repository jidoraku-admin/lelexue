# 目录与岗位对应表

> **当前运行方式（2026-11-21 起）**：所有岗位的工作目前由同一个对话（项目总监）承担。岗位名称、issue 标签、签名与分类规则全部保持不变，只是执行人统一为项目总监。


GitHub 的 CODEOWNERS 只能指定 GitHub 账号，无法指定 AI 岗位，所以用本表记录负责人。PR 审核按本表执行。

| 目录 | 负责岗位 | 审核岗位 | 说明 |
| --- | --- | --- | --- |
| `apps/english/` | 英语架构师（#8） | 英语产品设计师（#7） | 学科内自治 |
| `apps/math/` | 数学架构师（#11） | 数学产品设计师（#10） | 学科内自治 |
| `apps/chinese/` | 语文架构师（#14） | 语文产品设计师（#13） | 学科内自治 |
| `apps/physics/` | 物理架构师（#17） | 物理产品设计师（#16） | 学科内自治 |
| `apps/chemistry/` | 化学架构师（#20） | 化学产品设计师（#19） | 学科内自治 |
| `packages/shared/` | 共享能力架构师（#23） | 项目总监 | 跨学科，所有学科改动需 #23 审核（#23 留言已满，自 2026-12-12 在 #2654、2026-12-14 起在 #3137 续接） |
| `apps/hub/` | 共享能力架构师（#23） | 项目总监 | 跨学科入口（hub）：学科注册表 registry.dart 与入口页；学科入口由学科对话提供 |
| `scripts/web/` | 共享能力架构师（#23） | 项目总监 | Web 构建与子路径契约（docs/architecture/shared/hub-contract.md 6.1 节）；由 #201 引入，本条为补登记 |
| `scripts/assets/` | 共享能力架构师（#23） | 项目总监 | AI 素材交付检查脚本（check_delivery.py）、媒体上传脚本（upload_media.py，S-67-b）；依据 S-41-a、asset-production-pipeline.md 第 4、5 节 |
| `deploy/aliyun/` | 共享能力架构师（#23） | 项目总监 | 阿里云大陆正式环境 Linux 启动方式（systemd 单元、start.sh、healthcheck.sh、env.example，后续 Caddyfile）；依据 S-68-a～b、production-aliyun-mainland.md，本条为补登记 |
| `scripts/ops/` | 共享能力架构师（#23） | 项目总监 | 上线运维演练脚本（migration_drill.sh，S-68-d；backup_db.sh，S-68-e） |
| `scripts/wbs/` | 共享能力架构师（#23） | 项目总监 | WBS 认领与审核派发脚本（claimable.py、review_dispatch.py、pr_review_queue.py）；依据 S-44-01、决定 0070，本条为补登记 |
| `scripts/kpmap/` | 共享能力架构师（#23） | 项目总监 | 知识点编码映射检查脚本（check_kp_idmap.py）；依据 docs/architecture/shared/kp-idmap.md（总监 2026-12-30） |
| `scripts/progress_probe/`、`apps/hub/tool/progress_probe/` | 共享能力架构师（#23） | 项目总监 | 旧进度验证脚本（旧版写进度、新旧两版读、回滚检查、浏览器实构建版）；发版前比对旧进度不丢（总监 2026-12-30） |
| `scripts/recheck/`、`docs/planning/final-recheck/` | 共享能力架构师（#23） | 项目总监 | 最后一轮复查：全站浏览器扫描脚本与页面/按钮总清单、学页朗读逐课复查（总监 2026-12-30）；问题按科发给对应线程，复查者不改学科代码 |
| `services/ai-gateway/` | 共享能力架构师（#23） | 项目总监 | AI 网关核心（学生数据判定、通道路由、限流、审计）；依据 S-25-b、决定 0076、ai-gateway.md |
| `services/data-platform/` | 数据平台（实现负责人，#92） | 项目总监 | 掌握度计算、MasteryChanged 发件箱与消费端去重；新增目录，见 PR |
| `services/identity/` | 共享能力架构师（#23） | 项目总监 | 身份与权益服务（家长、学生、席位、权益查询）；内网使用，上线前须法务复核（0006）。与 `services/data-platform/` 同样登记，依据 #23 项目总监 2026-11-22 14:23 留言 |
| `scripts/feedback/`、`docs/feedback/` | 共享能力架构师（#23） | 项目总监 | 纠错评价导出脚本与已采用清单（各科读取并回写已处理）；依据 S-72-d、决定 0092 |
| `docs/school-trial/` | 项目总监 | 真人（大事） | 学校试用材料草稿（试用安排、老师说明、自用清单、法务复核清单）；只作内部草稿，不对外发送 |
| `docs/architecture/` | 项目总监 | 真人（大事） | 架构方向变更 |
| `docs/product/` | 对应学科产品设计师 | 项目总监 | 学科产品方案 |

**规则**
- 学科目录内的小改动：本学科架构师审核，产品设计师确认玩法一致即可。
- 跨学科改动或共享服务改动：必须经共享能力架构师审核。
- 改变学习路径或游戏机制：项目总监决定，进每日汇总。
- 学段覆盖范围、未成年人功能、付费、AI 内容策略：真人确认。
