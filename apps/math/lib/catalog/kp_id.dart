// 知识点编号校验（MA-49-e，审计 D2）：全数学包只用这一个函数，
// 规则 `math.<年级码>.<版本码>.uNN.kNNN`（共通 README §1.5）。
// 年级码 g1～g12；版本码只许 v1 或 v2（与服务端一致，MA-204；换册换年级改 g/u，不改 v）。
final RegExp knowledgePointIdPattern = RegExp(
  r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$',
);

bool isValidKnowledgePointId(String id) => knowledgePointIdPattern.hasMatch(id);
