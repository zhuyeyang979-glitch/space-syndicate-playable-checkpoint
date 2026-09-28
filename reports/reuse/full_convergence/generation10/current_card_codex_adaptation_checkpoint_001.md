# 当前公开卡牌图鉴适配交接

本轮完成范围：沿现有主菜单、CardCodexBrowser、CardUI 详情、CodexNavigationRuntimeController 适配当前公开目录。工作分支与 HEAD 保持不变，改动未提交或推送。

## 实际目录

权威读取位置为 scripts/v075/cards/v075_card_definition_registry.gd 的 all_definition_ids / definition。新增的 v075_card_codex_projection.gd 只投影当前 Definitions、Combat、Capabilities、Facilities、Warehouse 与现有展示 token，不另建规则目录。

| 归属 | 设施 | 怪兽 | 军队 | 合计 |
| --- | ---: | ---: | ---: | ---: |
| 标准牌 | 72 | 144 | 72 | 288 |
| 起始牌 | 12 | 0 | 0 | 12 |

实际导出 300 个唯一稳定身份。当前列表成员与权威集合逐项一致；原生输入翻过 30 页，访问 300 个条目。未用旧 348 张目录填充当前列表；旧 348 测试仅证明其原有兼容路径。没有删除历史 UID，也没有删除输入文件。

## 实现位置

- scenes/main.tscn：在现有 V075 Main 接通现有卡牌 source/snapshot、只读 query、navigation 和 flow；原主菜单资料库按钮进入卡牌浏览。
- card_codex_public_source_service.gd / card_codex_public_source_adapter.gd / v075_card_codex_projection.gd：以稳定 definition ID 枚举、校验和投影当前卡牌。当前分支与旧 DTO 路径明确区分。
- card_codex_public_snapshot_service.gd / card_codex_detail_snapshot.gd：名称、来源、类别能力、等级、费用、数值和同类型同主色四级标准牌对照来自权威投影；不维护另一本手写规则。
- compendium_readonly_query_port.gd：卡牌域检查其实际依赖，拒绝 ID 与序号矛盾、未知/退役/显示名称身份与私有通道。
- card_codex_browser.gd / codex/card_codex_thumbnail_card.gd / codex_compendium_surface.gd：复用现有缩略图、悬停与双击详情；悬停只更新预览，装饰层不截获输入。
- codex_navigation_runtime_controller.gd / compendium_application_flow_controller.gd / menu_lifecycle_application_flow_controller.gd：用现有导航 owner 保留分页、分类和滚动，并复用返回主菜单、暂停与继续逻辑。
- card_illustration_layer.gd：稳定 ID 关联现有绘图组件。三类设施缺少合适卡面图，使用现有设施模型和现有预览 renderer 通过真实 MCP 渲染三张 PNG，并完整 base64 回读比对；未增加新模型或用占位图隐藏条目。
- tests/current_card_codex_production_test.gd：加载实际 Main，通过原生鼠标输入验证浏览、详情、返回和活动对局只读。

共 19 个手动修改/新增文件；另有 Godot 自动生成的 2 个 UID 与 3 个 PNG 导入文件，均做了完整 MCP 回读及字节比较。

## 当前图鉴行为证据

原生场景测试 final-current_card_codex_production_test-002.json：3,973 检查通过，退出 0、stderr 空、诊断 0。覆盖 300 身份与映射、四级详情、真实全部翻页、双击同卡、分类/分页/非零滚动返回、非法 ID/重复/序号矛盾拒绝，以及七个对局组件不变。活动对局先以 1× 实际推进至 tick 13，暂停后浏览图鉴，再返回并恢复 1×。

可见窗口路径：主菜单 → 资料库 → 起始生命工厂详情 → 返回列表 → 怪兽分类第 2 页 → 滚动 73 → 双击棱刃重甲 I → 同卡详情 → 返回原分类/页/滚动 73 → 主菜单。稳定身份为 starter.facility.factory.life.rank_1 和 monster.prism_blade_colossus.energy.rank_1。MCP 4235 原始响应正常停止，4236 确认 is_playing_scene=false；4234 当前运行日志为空。

只将成功的按钮返回与 wheel_down 输入作为通过证据。早期 numeric button:5 实际回报左键、4207 RPC 方法错误、Escape 仅发送成功而未确认返回，均保留原件，不算通过。窗口自动操作不是 Human Green。

## 范围与遗留

19 个文件获得本轮精确哈希的独立源码/原生行为复核；不沿用旧 reviewer 的授权来覆盖新源码。旧 source008、preflight014、20/4833/2000 零差异、139/50/197 及其原始证据全部保留；其旧输入绑定不作为当前新代码 PASS。

5 项相关兼容/导航/UI 检查通过；smoke_test.gd --check-only 编译通过。完整 smoke_test.gd 行为测试未执行，继续待完成。两个旧 cutover 测试真实失败并保留：它们依赖本轮开始前 Main 已不存在的旧 RuntimeServices / RuntimeGameScreen / QA save coordinator 结构。当前实际 Main 路径由新 3973 项测试覆盖，不能将两个 FAIL 改写成 PASS。

可见呈现仍有既有通用卡面类别字形回落“行”的问题，复合类别标签在本轮前已存在；主标题、分类文字、来源与详情数值正确。它不代表卡牌属于旧行动牌。Escape 返回尚未被本轮窗口验证确认。

连续性存在实际接纳差异：旧 Deck preflight 消费器要求 new_asset_count 为 0，且普通源码证明只接纳文本 write/read；本轮三个派生 PNG 是真实新增资源，实际 MCP save_png/base64 回读不能冒称文本写入或填报新增资产为 0。本轮不修改消费器或扩大旧授权，不伪造 preflight015。最终 Resume 结果与下一项选择见附加记录。

Required Gate、资产发布、production green、human green、商业完成均保持未通过。历史 63 项资产缺口未被引入本轮前置条件。没有实现现金经济、改写手牌流程、重建独审恢复任务或执行 reset/stash/clean。

## 19 文件精确哈希

| 路径（相对原工作区） | SHA256 |
| --- | --- |
| scripts/presentation/v075_card_codex_projection.gd | 04c2978a5bfca27fe7723f73b5a0f637f800aafe14b6d7c3ec60dd94f60a1e36 |
| scripts/runtime/card_codex_public_source_adapter.gd | e57ca67c1ed04b3951f00c1cf0ee11d966faa86465fbe22b1a6c802076451134 |
| scripts/runtime/card_codex_public_source_service.gd | 1beb62d48f11cc9ca3cd2597e3d2659c1b339e10d9a14994eaf5a5b58b93ca73 |
| scripts/ui/card_illustration_layer.gd | b7a88ee5fef3b8af9e2b6de1825c09d75dacf1de56e533a14216078753ca5d51 |
| scripts/presentation/compendium_readonly_query_port.gd | 1f9f0d0ee7d168154defdd82c7bd002da8b8257ff658a42976213bf5ee86d49f |
| scripts/runtime/card_codex_public_snapshot_service.gd | f1a32bbb5790033a165ab59801eb8199d9b18803de4b861cca5d953587ebe1c6 |
| scripts/runtime/codex_navigation_runtime_controller.gd | 1333d4b8a1bd667f271346befb5c07d376534f83813388fecdef2359bde09941 |
| scripts/ui/codex_compendium_surface.gd | 3b0930952d45a2bd6afaa860c338e072d895b046afeaecf7944f74f65808ed54 |
| scripts/runtime/compendium_application_flow_controller.gd | 1ff6c18e3832dfe190f11129457b17954bd92caacacce8a318aae814cf985904 |
| scripts/runtime/menu_lifecycle_application_flow_controller.gd | 877cbc130ca2b0f72ffc9b3eb0282f51b1c1bdc389dd20ac210f8f29594822c3 |
| scenes/main.tscn | b8c94e3ac341d6eac1fe02738187a1cc334307effbad6bf79027ec6b5235093e |
| scripts/viewmodels/card_codex_detail_snapshot.gd | 8d07694506713e8ab2b06b1f69b836dcb3c856819878474dd9e81e7c78a9f074 |
| tests/current_card_codex_production_test.gd | bd371d5b2a07c39040a14c164748a755024b0222d09c26641a48207b6efa671c |
| scripts/ui/codex/card_codex_thumbnail_card.gd | f082f7ae17653c62f3d6e081c3900f4d79eb7e0e2634d8f60e578b68ea0ef01c |
| scripts/ui/card_codex_browser.gd | 326fca1a000d323a0de406162a19a823a1a45411dad11b5ced3f07b78aed2aa3 |
| assets/presentation/current_codex/model.facility.factory.base.png | a4d7eea8b739eb4d488ec17d041634844074467d4777d5ec9fe68aaff52b2ca2 |
| assets/presentation/current_codex/model.facility.market.base.png | ad448be4857b8c30d281e4d288e01753786e275c80aa282d84e2768c12c7c4e8 |
| assets/presentation/current_codex/model.facility.warehouse.base.png | a88e05cd388656f4122537d59e247bccf921cab49d4091b05ca2d73b88e50d56 |
| assets/presentation/current_codex/README.md | 9c5c3bb25b20e16b06c01ecca9e3303b0337f3a0a1deff7e09d064a5a0a1165b |

## 本轮新基线绑定

20 项原生基线全部通过：4833 检查、2000 次确定性回放、0 差异；执行前后 4736 个输入完整 payload 一致。每份 runner 原件和 stdout/stderr capture 重新校验 SHA256，全部退出 0、required/found marker 为 true、stderr 空、诊断 0。原件没有修改。此次执行由既有开发入口的 storage Check 校验 E: 后调用同一原生 runner，显式传入 E: 日志目录与必需完成标记；未建立新 runner。

旧 139/50/197 证明只复用到未修改的连续性工具范围，不称其证明当前候选已被接纳。本轮不重跑它们来替代新资产证明。

## 证据定位

证据根：E:/SpaceSyndicateData/evidence/codex-current-catalog-20260908-001

- actual-current-catalog-300-001.json / current-catalog-composition-audit-001.json：真实目录与身份。
- actually-referenced-codex-art-001.json：300 张牌实际使用的 12 个卡图文件；逐一存在，原生测试逐卡核对加载和映射。
- final-current_card_codex_production_test-002.json：3973 项现役场景输入测试。
- affected-tests-accounting-001.json：相关测试、两份旧夹具 FAIL、完整 smoke 未执行、编译检查独立记账。
- native20-current-codex-bound-audit-001.json：本轮 20 / 4833 / 2000 零差异与前后输入绑定。
- independent-current-codex-scoped-final-review-001.json：19 文件精确哈希独立审查。
- independent-codex-window-and-preflight-supplement-001.json：可见窗口补核和现有 preflight 对 PNG 证明格式的具体差异。
- actual-codex-product-mcp-index-001.json：4000–4256 全部 257 次实际请求/响应/元数据哈希，含失败原件；不是门禁自动接纳声明。
- generated-uid-import-mcp-readback-001.json：2 新 UID 与 3 导入文件完整回读。
- historical-evidence-preservation-001.json：旧 source008/preflight014/native20/139-50-197 证据哈希与历史 UID 保全。

本检查点不提前声明其后 Registry / 视图刷新结果。最终正常入口以随后实际保存的 final-normal-resume-002.json 为准；现有解析器的内存核对已确认 DONE 的两项仍为 DONE，旧 Main 输入绑定会产生 HOLD，不会据此将旧任务重建为待办。
