# 家长与学生从属（17.2）产出审核（EN-T-164，英语-67）

- 关联：#2、#1642；依据：0032、0028、WBS EN-T-087；审核对象：apps/english/lib/domain/student_accounts.dart（PR #894）

## 检查项与结论
| 检查项 | 结果 |
|---|---|
| 登录名 4–16 位小写字母数字、保留词不可用 | 通过：`isStudentLoginName` |
| 口令 6–32 位且不等于登录名 | 通过：`isStudentPassword` |
| 学生不能自行注册/改口令，创建与重置只由已登录家长发起 | 通过：家长未登录返回 forbidden，且不发请求 |
| 错误码映射（login_name_taken、no_seat、forbidden、not_found、网络） | 通过 |
| 学生登录只认 kind=STUDENT；上线开关关闭不发请求（0028，2027-01-02） | 通过 |
| 测试 | `flutter test test/student_accounts_test.dart`：6 个用例全部通过 |
| 静态检查 | `flutter analyze`：No issues found（main @ 2a3c6a7f） |

## 备注（不阻塞）
WBS 状态写明界面与真实传输层待接，属后续开发泳道；未成年人条款上线前仍须法务复核。

## 结论
EN-T-087 客户端部分产出审核通过。
