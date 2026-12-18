# Changelog

## [0.301.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.300.0...action_mcp/v0.301.0) (2026-12-18)


### ⚠ BREAKING CHANGES

* removes the never-used min_threads, max_threads, max_queue, connects_to and client_session_store_type settings and Tool.resumable_steps.

### Features

* **apps:** vendor ext-apps 2.1.0 ([3889400](https://github.com/seuros/action_mcp/commit/3889400abcc9361c3ad4fc55882410bf2946448f))


### Bug Fixes

* a fresh install authenticates; invalid tool types fail at definition ([bd52e25](https://github.com/seuros/action_mcp/commit/bd52e2585b6a12bd5d295fb2738bd74dbbc34ac5))
* load app/mcp on the first registry read whatever profile is active ([b690815](https://github.com/seuros/action_mcp/commit/b6908155d2c91d681a23ca039da5ef801e4bb937))


### Miscellaneous Chores

* breaking changes bump the minor version before 1.0 ([7c4481c](https://github.com/seuros/action_mcp/commit/7c4481c83458d2a87e7c76a37bd344abe88d8ab5))

## [0.300.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.205.0...action_mcp/v0.300.0) (2026-12-16)


### Features

* ActionMCP::Server::StatelessRequest and Tool.asks_for_input! ([#280](https://github.com/seuros/action_mcp/issues/280)) ([51a8726](https://github.com/seuros/action_mcp/commit/51a8726be435986e85a7a06a1d1ea8fae01f7b96))
* serve stateless MCP (2026-07-28) beside stateful sessions ([#279](https://github.com/seuros/action_mcp/issues/279)) ([e2d26d7](https://github.com/seuros/action_mcp/commit/e2d26d708e467a8c32b069dd7409045082cba433))


### Bug Fixes

* count ToolExecutionJob transient retries on the job, not ActiveJob executions ([#276](https://github.com/seuros/action_mcp/issues/276)) ([eaba39d](https://github.com/seuros/action_mcp/commit/eaba39d75f8a6bb8c7b2269a9d7ea72ec966214f))
* resume task-mode tools with the client's elicitation answer ([#278](https://github.com/seuros/action_mcp/issues/278)) ([1129e37](https://github.com/seuros/action_mcp/commit/1129e37e5d27cccaca94d1596a0b67e667534a1c)), refs [#269](https://github.com/seuros/action_mcp/issues/269)

## [0.205.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.204.1...action_mcp/v0.205.0) (2026-12-08)


### Features

* **apps:** vendor ext-apps 2.0.4 ([8d4fc90](https://github.com/seuros/action_mcp/commit/8d4fc907564b9d9a29360bcc04b1db64a8ea30bf))


### Bug Fixes

* **apps:** bind ext-apps App class for the bridge bootstrap ([6e044f4](https://github.com/seuros/action_mcp/commit/6e044f4a3a23fa2ee7ff7ade82ee906aca487c15)), closes [#266](https://github.com/seuros/action_mcp/issues/266)

## [0.204.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.204.0...action_mcp/v0.204.1) (2026-11-30)


### Bug Fixes

* stop loading ActiveModel-based classes during non-eager boots ([#264](https://github.com/seuros/action_mcp/issues/264)) ([9f6db8b](https://github.com/seuros/action_mcp/commit/9f6db8b0fa27fb3121f5efe5532e2732e38a1454))

## [0.204.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.203.0...action_mcp/v0.204.0) (2026-11-30)


### Features

* **deps:** drop multi_json runtime dependency, use JSON directly ([97c8827](https://github.com/seuros/action_mcp/commit/97c88276ff91f76ea68b990932a1bf04bde800d7))

## [0.203.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.202.0...action_mcp/v0.203.0) (2026-11-10)


### Features

* schema keywords take Ruby-style names and procs resolved per session and user ([#255](https://github.com/seuros/action_mcp/issues/255)) ([d5838f8](https://github.com/seuros/action_mcp/commit/d5838f8ea7b00f612372e0069d293a46f7bd834f))


### Bug Fixes

* task-augmented tool calls run, carry the caller's identity, and fail visibly ([#257](https://github.com/seuros/action_mcp/issues/257)) ([f17fe56](https://github.com/seuros/action_mcp/commit/f17fe562c9f76bc29b95204f2d5be8e6348ba188))

## [0.202.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.201.3...action_mcp/v0.202.0) (2026-11-10)


### Features

* collection takes JSON Schema keywords and applications register vendor JSON-RPC methods ([#253](https://github.com/seuros/action_mcp/issues/253)) ([74313d0](https://github.com/seuros/action_mcp/commit/74313d04957810039432b208df743ed9c4b9aca2))
* tools, prompts and resource templates read the request _meta through request_meta ([aa59c72](https://github.com/seuros/action_mcp/commit/aa59c721303303550732fea1a6eef00d48d4e864))

## [0.201.3](https://github.com/seuros/action_mcp/compare/action_mcp/v0.201.2...action_mcp/v0.201.3) (2026-10-27)


### Bug Fixes

* exceptions raised while a prompt or tool performs reach Rails.error instead of vanishing into the error response ([#238](https://github.com/seuros/action_mcp/issues/238)) ([21e1f31](https://github.com/seuros/action_mcp/commit/21e1f31fb1c9916520158d9322da762650531c8b))

## [0.201.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.201.1...action_mcp/v0.201.2) (2026-10-23)


### Bug Fixes

* defer MCP component loading to first registry read when Rails boots without eager loading ([#236](https://github.com/seuros/action_mcp/issues/236)) ([d88c58c](https://github.com/seuros/action_mcp/commit/d88c58cf9a1cdd64541c581dc2dcafcb9c3add22))

## [0.201.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.201.0...action_mcp/v0.201.1) (2026-10-18)


### Bug Fixes

* validate built-in tool content once, not again on serialization ([aeb990e](https://github.com/seuros/action_mcp/commit/aeb990e0258e9219c33c52725e4bb9a8c1e0c6d7))

## [0.201.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.200.2...action_mcp/v0.201.0) (2026-09-08)


### Features

* add session_data to Current ([158ad1a](https://github.com/seuros/action_mcp/commit/158ad1aaed32b8aa5bf20792123dc7cefd9a490f))

## [0.200.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.200.1...action_mcp/v0.200.2) (2026-08-06)


### Bug Fixes

* migrate to MultiJSON constant (multi_json &gt;= 1.21) ([80ea1c0](https://github.com/seuros/action_mcp/commit/80ea1c0f5a21bffc63c823898e244a8f3864b969))

## [0.200.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.200.0...action_mcp/v0.200.1) (2026-08-05)


### Bug Fixes

* stop Session after_initialize block leaking into host app models ([036882d](https://github.com/seuros/action_mcp/commit/036882d2b70ebee296b5aca572a4159a72372a40))

## [0.200.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.111.1...action_mcp/v0.200.0) (2026-07-15)


### Features

* complete mcps app implementation ([87f525e](https://github.com/seuros/action_mcp/commit/87f525e090bae94c4a018890701357393e9c99d3))
* consolidate on MCP 2025-11-25 protocol, validation, completions, client notifications ([72bbb1c](https://github.com/seuros/action_mcp/commit/72bbb1cd8de14d1c8379f5a218b143cf8a74adff))
* MCP Apps compiled views with vite plugin, browser bridge, generators, dev loop ([69a18f7](https://github.com/seuros/action_mcp/commit/69a18f7d0b1b0bd42dd10276d3b8fadd4be66882))


### Bug Fixes

* **test:** stop configuration_integration_test from polluting global state ([0e048c8](https://github.com/seuros/action_mcp/commit/0e048c8572c96f4a0675eb1381421437879c3e9c))
* **vite-plugin:** keep public/ assets out of compiled view output ([bfef8e4](https://github.com/seuros/action_mcp/commit/bfef8e48388abf2c88932cc1501e1750987366cb))

## [0.111.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.111.0...action_mcp/v0.111.1) (2026-06-18)


### Bug Fixes

* **tools:** return -32602 for undeclared params on strict tools ([3f86981](https://github.com/seuros/action_mcp/commit/3f86981b2fad14e897a9bf8b8e4292bd03987ccc))

## [0.111.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.110.2...action_mcp/v0.111.0) (2026-06-17)


### Features

* complete MCP Apps support ([#224](https://github.com/seuros/action_mcp/issues/224)) ([82bd141](https://github.com/seuros/action_mcp/commit/82bd1415258d487b83af034f9eff600c8fb151d4))
* **tools:** add alias_property support ([#226](https://github.com/seuros/action_mcp/issues/226)) ([f514738](https://github.com/seuros/action_mcp/commit/f514738f7b96c6eaa85130001572343f0b84598a))

## [0.110.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.110.1...action_mcp/v0.110.2) (2026-05-28)


### Bug Fixes

* drop deprecated require_dependency ([#222](https://github.com/seuros/action_mcp/issues/222)) ([ca30d98](https://github.com/seuros/action_mcp/commit/ca30d9865a7ee4656f47f61ec86df64a38b4bb06))

## [0.110.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.110.0...action_mcp/v0.110.1) (2026-05-19)


### Bug Fixes

* render_ui(template:) works in API-only Rails hosts ([#220](https://github.com/seuros/action_mcp/issues/220)) ([cf9389b](https://github.com/seuros/action_mcp/commit/cf9389b69e76a37d6e8533f8fd06901f07a7f139))

## [0.110.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.109.0...action_mcp/v0.110.0) (2026-05-15)


### Features

* add DNS rebinding / host authorization note to security section ([#214](https://github.com/seuros/action_mcp/issues/214)) ([ee31ed0](https://github.com/seuros/action_mcp/commit/ee31ed059da0e52b5a6fe0cefad0ebe90dd31015)), closes [#208](https://github.com/seuros/action_mcp/issues/208)
* add MCP Apps support (renders_ui DSL, weather dashboard demo) ([#212](https://github.com/seuros/action_mcp/issues/212)) ([612b9a3](https://github.com/seuros/action_mcp/commit/612b9a39098b853c4d8bb222d15a2b58ca164105))


### Bug Fixes

* align tasks/* with MCP 2025-11-25 spec ([#219](https://github.com/seuros/action_mcp/issues/219)) ([8d96ccc](https://github.com/seuros/action_mcp/commit/8d96cccffaf6eb918bd5f4fac0de4a03eb51a9e2))
* mcp apps cleanup ([#218](https://github.com/seuros/action_mcp/issues/218)) ([27a2298](https://github.com/seuros/action_mcp/commit/27a22985850dd9198fddfe18e46bfe0d19ee88c3))

## [0.109.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.108.0...action_mcp/v0.109.0) (2026-04-21)


### Features

* implement MCP elicitation with form and URL modes ([#210](https://github.com/seuros/action_mcp/issues/210)) ([c8fb0d1](https://github.com/seuros/action_mcp/commit/c8fb0d1dfd7245fe92efe78b2ea52b8aa6898c19))
* implement spec-compliant cursor pagination for all list endpoints ([#206](https://github.com/seuros/action_mcp/issues/206)) ([10e6fba](https://github.com/seuros/action_mcp/commit/10e6fbaf60b76cda597383a03d8265b3f65c68b1))
* pass _meta through resources/read path ([#211](https://github.com/seuros/action_mcp/issues/211)) ([e495469](https://github.com/seuros/action_mcp/commit/e49546963542c5a8374b9bb3938546618ded5851))


### Bug Fixes

* include Allow header in 405 response per RFC 9110 ([#213](https://github.com/seuros/action_mcp/issues/213)) ([0866046](https://github.com/seuros/action_mcp/commit/086604651c43901f49fce6029d72ef9002343b24)), closes [#209](https://github.com/seuros/action_mcp/issues/209)
* use Rails.error.report in controller rescues for proper error tracking ([#216](https://github.com/seuros/action_mcp/issues/216)) ([6ab37d7](https://github.com/seuros/action_mcp/commit/6ab37d7fc54e175a2e70d843d3a0913e5ad26964))

## [0.108.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.107.1...action_mcp/v0.108.0) (2026-04-08)


### Features

* add resource template test helpers ([f547429](https://github.com/seuros/action_mcp/commit/f5474291cbe0303d858217160cadd18e645a0435))


### Bug Fixes

* **docs:** correct TestHelper method names and argument order ([f83bce6](https://github.com/seuros/action_mcp/commit/f83bce62002d8d0ea7ea1a206839734621c478af))
* guard against nil session when client sends unknown Mcp-Session-Id on initialize ([c47b7e7](https://github.com/seuros/action_mcp/commit/c47b7e75170d25268f3592f1e939f93389213579))
* guard against nil session when client sends unknown Mcp-Session-Id on initialize ([0d24a8b](https://github.com/seuros/action_mcp/commit/0d24a8be92ad1bd4c4ae3baa5ecfa7205201db68))
* handle wildcard registry in register/unregister methods ([34fe999](https://github.com/seuros/action_mcp/commit/34fe9991d35bb96163c7f887c79f2eb65e26cbfa))
* handle wildcard registry in register/unregister methods ([65dc921](https://github.com/seuros/action_mcp/commit/65dc9217fca77a0340bf0ce66c8679cd6d0dff57))
* remove extra empty line to satisfy rubocop ([ca75f13](https://github.com/seuros/action_mcp/commit/ca75f130a7b3c92932b22b3355809816983a807c))

## [0.107.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.107.0...action_mcp/v0.107.1) (2026-03-19)


### Bug Fixes

* handle object type in property DSL without ActiveModel coercion ([b366895](https://github.com/seuros/action_mcp/commit/b366895229dcbefc37993ddd0b9d672dea50cbec))

## [0.107.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.106.1...action_mcp/v0.107.0) (2026-03-04)


### Features

* add configure_session hook to Gateway for persistent auth context ([#193](https://github.com/seuros/action_mcp/issues/193)) ([34be37f](https://github.com/seuros/action_mcp/commit/34be37f1679dd2cd50b51283d292a42a7443b436))
* generate mcp.ru and bin/mcp on install, fix Engine references ([#191](https://github.com/seuros/action_mcp/issues/191)) ([42f8c47](https://github.com/seuros/action_mcp/commit/42f8c47a33781940ef25867f9351df665b03b9db))

## [0.106.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.106.0...action_mcp/v0.106.1) (2026-02-25)


### Bug Fixes

* typo in patch ([02d9c95](https://github.com/seuros/action_mcp/commit/02d9c95e31373ef7c7f547f2574da555cf8e8560))

## [0.106.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.105.0...action_mcp/v0.106.0) (2026-02-24)


### Features

* Implement static resources for resources/list endpoint ([#187](https://github.com/seuros/action_mcp/issues/187)) ([ba4e428](https://github.com/seuros/action_mcp/commit/ba4e4286767e2fa1879adb676e2f716b1961f16b))

## [0.105.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.104.1...action_mcp/v0.105.0) (2026-02-04)


### Features

* Allow a base path to be set ([#179](https://github.com/seuros/action_mcp/issues/179)) ([#180](https://github.com/seuros/action_mcp/issues/180)) ([b92bcf5](https://github.com/seuros/action_mcp/commit/b92bcf5ef7ae0b9ebe33bd12a952b967044ff08d))

## [0.104.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.104.0...action_mcp/v0.104.1) (2026-01-23)


### Bug Fixes

* Move `ALLOWED_IDENTITY_KEYS` to a configurable option ([#176](https://github.com/seuros/action_mcp/issues/176)) ([#177](https://github.com/seuros/action_mcp/issues/177)) ([f9c9453](https://github.com/seuros/action_mcp/commit/f9c9453fc4b2aa1dea881329edc84bdbd0498ef7))

## [0.104.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.103.0...action_mcp/v0.104.0) (2026-01-08)


### Features

* add server instructions for LLM guidance ([#174](https://github.com/seuros/action_mcp/issues/174)) ([d2fd158](https://github.com/seuros/action_mcp/commit/d2fd15816d9ebb4c3da2dee63ee8d0e5a94e2e57))

## [0.103.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.102.0...action_mcp/v0.103.0) (2026-01-01)


### Features

* Add Rails edge/dev testing support ([#173](https://github.com/seuros/action_mcp/issues/173)) ([9eefc16](https://github.com/seuros/action_mcp/commit/9eefc163a838c148981ead782029a72abc204720))


### Bug Fixes

* add Rails edge/dev testing support to CI ([#171](https://github.com/seuros/action_mcp/issues/171)) ([fa80f3b](https://github.com/seuros/action_mcp/commit/fa80f3b8b0043d6d107658602b403d3489564b30))

## [0.102.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.101.0...action_mcp/v0.102.0) (2025-12-11)


### Bug Fixes

* embedded resource format per MCP spec ([#168](https://github.com/seuros/action_mcp/issues/168)) ([a838927](https://github.com/seuros/action_mcp/commit/a838927fb87714e1f89280a4b9948f6ba0cd266a))

## [0.101.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.100.1...action_mcp/v0.101.0) (2025-12-07)


### Features

* add structured content validation against output_schema ([#166](https://github.com/seuros/action_mcp/issues/166)) ([dbb18f2](https://github.com/seuros/action_mcp/commit/dbb18f29a41f15ffd64045c2584d213e1e6583c7))

## [0.100.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.100.0...action_mcp/v0.100.1) (2025-12-07)


### Bug Fixes

* tool execution fix and documention ([b0c2bef](https://github.com/seuros/action_mcp/commit/b0c2befef0a4a169f575aa2470a712ba82b8686e))

## [0.100.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.90.0...action_mcp/v0.100.0) (2025-12-03)


### ⚠ BREAKING CHANGES

* Servers must now use HTTP polling for async results instead of SSE push notifications.

### Features

* remove SSE support and implement HTTP Streamable transport ([#164](https://github.com/seuros/action_mcp/issues/164)) ([50d8b4c](https://github.com/seuros/action_mcp/commit/50d8b4cde7474f66602d16fb7f6238fa6db2aa7a))


### Bug Fixes

* clear the debug message. ([97f0509](https://github.com/seuros/action_mcp/commit/97f05091d604d8623fcbd4e7dd436c5a8a1b59fe))
* remove debug, they are noisy in dev ([fef019e](https://github.com/seuros/action_mcp/commit/fef019e1d41d5906a5dbdf6511a89ff4821309f6))

## [0.90.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.83.4...action_mcp/v0.90.0) (2025-11-26)


### ⚠ BREAKING CHANGES

* implement MCP 2025-11-25 Tasks with spec-compliant error handling ([#162](https://github.com/seuros/action_mcp/issues/162))

### Features

* implement MCP 2025-11-25 Tasks with spec-compliant error handling ([#162](https://github.com/seuros/action_mcp/issues/162)) ([311eed4](https://github.com/seuros/action_mcp/commit/311eed47e7290f521e1abf60ff2d84946e4d7b7c))


### Bug Fixes

* SQLite test locking with DatabaseCleaner and maxitest timeout ([#161](https://github.com/seuros/action_mcp/issues/161)) ([1c15e85](https://github.com/seuros/action_mcp/commit/1c15e852b2256c8e6e13b2f5363adc2d26f36b8e))
* tool/prompt re-registration when explicit name is set ([#159](https://github.com/seuros/action_mcp/issues/159)) ([fc4302f](https://github.com/seuros/action_mcp/commit/fc4302f3049711e7614b304892c173c3d5ed35fd)), closes [#152](https://github.com/seuros/action_mcp/issues/152)

## [0.83.4](https://github.com/seuros/action_mcp/compare/action_mcp/v0.83.3...action_mcp/v0.83.4) (2025-11-25)


### Bug Fixes

* suppress ActionMCP profile logs by default ([8979460](https://github.com/seuros/action_mcp/commit/89794608d24977a2c6f62bed85a5dacf48519546))

## [0.83.3](https://github.com/seuros/action_mcp/compare/action_mcp/v0.83.2...action_mcp/v0.83.3) (2025-11-14)


### Bug Fixes

* tool and prompt name collision in registry when using namespaces ([#156](https://github.com/seuros/action_mcp/issues/156)) ([7d851f6](https://github.com/seuros/action_mcp/commit/7d851f678e5da5ee04a718f8524f71e1510fb281))

## [0.83.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.83.1...action_mcp/v0.83.2) (2025-11-07)


### Bug Fixes

* Resolve tool registry namespace collision ([#152](https://github.com/seuros/action_mcp/issues/152)) ([#153](https://github.com/seuros/action_mcp/issues/153)) ([6defe70](https://github.com/seuros/action_mcp/commit/6defe70ac6688b04a7969951f3593e2ff382e81f))
* Resolve VSCode HTTP handshake timeout issue ([#151](https://github.com/seuros/action_mcp/issues/151)) ([#155](https://github.com/seuros/action_mcp/issues/155)) ([2777c62](https://github.com/seuros/action_mcp/commit/2777c62af3816a02f8fe911a145d39fdde51215f))

## [0.83.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.83.0...action_mcp/v0.83.1) (2025-11-03)


### Bug Fixes

* add missing list_profiles task ([d3d4102](https://github.com/seuros/action_mcp/commit/d3d41028423ec88eb1edff54aedf4ac5cf17b1a4))

## [0.83.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.82.0...action_mcp/v0.83.0) (2025-11-03)


### Features

* **security:** add gateway validation and improve error handling ([#148](https://github.com/seuros/action_mcp/issues/148)) ([94ab36a](https://github.com/seuros/action_mcp/commit/94ab36adcb9fd94c54b8b2808123acebf5f2a86c))

## [0.82.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.81.0...action_mcp/v0.82.0) (2025-09-13)


### Features

* add additional_props feature ([#142](https://github.com/seuros/action_mcp/issues/142)) ([14eafc1](https://github.com/seuros/action_mcp/commit/14eafc1fbc35486a3e1f0c04423b676c3f5bc185))
* implement mcp logging from spec ([#140](https://github.com/seuros/action_mcp/issues/140)) ([7f63929](https://github.com/seuros/action_mcp/commit/7f6392924bfcdbdbe334f2650a29caba08fed98d))


### Bug Fixes

* Fixing error reporting in Tools ([#139](https://github.com/seuros/action_mcp/issues/139)) ([746e28a](https://github.com/seuros/action_mcp/commit/746e28a1750a656a0ebbff2e7fa63c68255721c6))

## [0.81.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.80.1...action_mcp/v0.81.0) (2025-09-06)


### Features

* Add comprehensive Schema DSL 4 Tools ([#136](https://github.com/seuros/action_mcp/issues/136)) ([a7e78da](https://github.com/seuros/action_mcp/commit/a7e78dad51d9b1f5b4905691e9716e5f76ced221))

## [0.80.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.80.0...action_mcp/v0.80.1) (2025-09-01)


### Bug Fixes

* ResourceTemplate resolving fixes ([#133](https://github.com/seuros/action_mcp/issues/133)) ([b9fc876](https://github.com/seuros/action_mcp/commit/b9fc876e19f80a647064b197f7b0368036a7747d))

## [0.80.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.72.0...action_mcp/v0.80.0) (2025-07-28)


### Features

* Add JWT authentication and Rails Lens Annotation ([#131](https://github.com/seuros/action_mcp/issues/131)) ([2ebfd71](https://github.com/seuros/action_mcp/commit/2ebfd71431570db4cedf4c3006bba317fdcb888f))


### Bug Fixes

* configuration loading and profile merging ([#129](https://github.com/seuros/action_mcp/issues/129)) ([9b22aea](https://github.com/seuros/action_mcp/commit/9b22aea9381017ed3663c2900f4bf43bf5e76000))

## [0.72.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.71.1...action_mcp/v0.72.0) (2025-07-15)


### Features

* add consent helper to prevent destructive operations ([#128](https://github.com/seuros/action_mcp/issues/128)) ([4b82e1b](https://github.com/seuros/action_mcp/commit/4b82e1b946fbf01a498407571eb19bdce92bb036))


### Bug Fixes

* refactor Centralized messaging and notifications ([#125](https://github.com/seuros/action_mcp/issues/125)) ([f794683](https://github.com/seuros/action_mcp/commit/f794683514f77fb25939e04a2bd4cb5a44a76bfe))
* rename memory_session to remove confusion that it an abstrated session ([#127](https://github.com/seuros/action_mcp/issues/127)) ([5ac71ab](https://github.com/seuros/action_mcp/commit/5ac71abe7fcf87a2a14cd5d2c94a4c649d1ffbef))

## [0.71.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.71.0...action_mcp/v0.71.1) (2025-07-14)


### Bug Fixes

* correct client  implementation ([#123](https://github.com/seuros/action_mcp/issues/123)) ([6d63df1](https://github.com/seuros/action_mcp/commit/6d63df1d87a14ff2858eff802c9b845d992e6ef7))

## [0.71.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.70.0...action_mcp/v0.71.0) (2025-07-10)


### Features

* implement gateway in the main gem.  ([#121](https://github.com/seuros/action_mcp/issues/121)) ([a03977b](https://github.com/seuros/action_mcp/commit/a03977b778f6d60a923e8873a23a4c5deb73dadf))

## [0.70.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.60.2...action_mcp/v0.70.0) (2025-07-07)


### Features

* add session information tool and protocol version tool ([af13227](https://github.com/seuros/action_mcp/commit/af132276f5a243bdcbea2cf74c63f0af6182ab61))
* allow tools to be reloaded in dev mode. ([382ea1c](https://github.com/seuros/action_mcp/commit/382ea1c2b9f79370cffd16a5b00ce32adb7825d3))
* implement autoloading for MCP tools and prompts ([07ed6a1](https://github.com/seuros/action_mcp/commit/07ed6a11e84a270cd3bc3c947e5246ab158e9db5))
* new rake tasks to debug what happening in the database. ([7831f3f](https://github.com/seuros/action_mcp/commit/7831f3fc6e48b18236b124d37c11cdcd2513ab33))
* prepare to add capabilities in the last spec. ([7831f3f](https://github.com/seuros/action_mcp/commit/7831f3fc6e48b18236b124d37c11cdcd2513ab33))
* remove vibe option ([#117](https://github.com/seuros/action_mcp/issues/117)) ([1b081c6](https://github.com/seuros/action_mcp/commit/1b081c69d001a5e2f79cb99c7a91c3185a341aa4))


### Bug Fixes

* add reloading in dev, now you can edit your tools/prompts , the app will reload them. ([7831f3f](https://github.com/seuros/action_mcp/commit/7831f3fc6e48b18236b124d37c11cdcd2513ab33))
* implement protocol header detection ([#115](https://github.com/seuros/action_mcp/issues/115)) ([592da12](https://github.com/seuros/action_mcp/commit/592da124e08cea5f85ef9537143c97148f55cf2b))

## [0.60.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.60.1...action_mcp/v0.60.2) (2025-07-04)


### Bug Fixes

* restroy call syntax after linting issue ([6e35087](https://github.com/seuros/action_mcp/commit/6e35087c1ff51cc8d6b1b0bf4a395128114857f4))

## [0.60.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.60.0...action_mcp/v0.60.1) (2025-07-04)


### Bug Fixes

* consolidated protocol version constants ([#111](https://github.com/seuros/action_mcp/issues/111)) ([b8a8a0d](https://github.com/seuros/action_mcp/commit/b8a8a0d69547a56a806aaf6ca13b5de108f2d4ba))

## [0.60.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.55.2...action_mcp/v0.60.0) (2025-07-01)


### Features

* Replace SolidCable with SolidMCP for pub/sub messaging ([#108](https://github.com/seuros/action_mcp/issues/108)) ([8b7891f](https://github.com/seuros/action_mcp/commit/8b7891f8507ecad8f914e6d26148becad0a97eb6))
* support protocol 2025-06-18, nicknamed "Dr. Identity McBouncer". ([#110](https://github.com/seuros/action_mcp/issues/110)) ([554fd77](https://github.com/seuros/action_mcp/commit/554fd77c79643f315d520ad860e9a49b2e6024f0))

## [0.55.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.55.1...action_mcp/v0.55.2) (2025-06-24)


### Bug Fixes

* update install generator name ([1e8ed8c](https://github.com/seuros/action_mcp/commit/1e8ed8ce22fb488149e5e6d9d868ebac1542a38d))

## [0.55.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.55.0...action_mcp/v0.55.1) (2025-06-23)


### Bug Fixes

* rename client to relect new usage ([#102](https://github.com/seuros/action_mcp/issues/102)) ([18fa9d6](https://github.com/seuros/action_mcp/commit/18fa9d6e25871b54c900c7602826c83c31b7c52d))
* test generators ([#105](https://github.com/seuros/action_mcp/issues/105)) ([9ae1edf](https://github.com/seuros/action_mcp/commit/9ae1edf7ab8aae639c95dd4ab880bda8d5495999))

## [0.55.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.54.0...action_mcp/v0.55.0) (2025-06-12)


### Features

* add separate client and server session store configuration ([#101](https://github.com/seuros/action_mcp/issues/101)) ([11c433b](https://github.com/seuros/action_mcp/commit/11c433b960d08192164b916431ad81a1d383c4c1))


### Bug Fixes

* typo in template ([915ff76](https://github.com/seuros/action_mcp/commit/915ff7689318d1a104ac25890c30d4402fe68fa9))

## [0.54.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.53.0...action_mcp/v0.54.0) (2025-06-08)


### Features

* Gem can work databaseless for dev/test ([#98](https://github.com/seuros/action_mcp/issues/98)) ([986b69d](https://github.com/seuros/action_mcp/commit/986b69d995920d0a400229776d3583e709656536))

## [0.53.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.52.2...action_mcp/v0.53.0) (2025-06-08)


### Features

* add client oauth ([#97](https://github.com/seuros/action_mcp/issues/97)) ([641b0d9](https://github.com/seuros/action_mcp/commit/641b0d9f0bf48590fa43dbeae46e0c2f4265d494))
* Add OAuth 2.1 authorization server implementation ([#95](https://github.com/seuros/action_mcp/issues/95)) ([8c5f315](https://github.com/seuros/action_mcp/commit/8c5f3158e4f41665a30a5b94dbf07bf4a8365e85))
* auth field to session ([#96](https://github.com/seuros/action_mcp/issues/96)) ([b2c71db](https://github.com/seuros/action_mcp/commit/b2c71dbc0f7c360cf55e1bfce75d7532d92bc0d6))
* implement Oauth 2.1 spec ([#93](https://github.com/seuros/action_mcp/issues/93)) ([362df6c](https://github.com/seuros/action_mcp/commit/362df6c8a7d21d8df6dae84c46ddd3922cac24f4))

## [0.52.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.52.1...action_mcp/v0.52.2) (2025-06-06)


### Bug Fixes

* split server classes too ([4c940f6](https://github.com/seuros/action_mcp/commit/4c940f6d7dc0afa7c168c096926e7cedc6604d78))

## [0.52.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.52.0...action_mcp/v0.52.1) (2025-06-06)


### Bug Fixes

* autoloading bug ([3488c62](https://github.com/seuros/action_mcp/commit/3488c625b88266f17c16bf1b3bfac4f91686f80f))

## [0.52.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.51.0...action_mcp/v0.52.0) (2025-06-06)


### Features

* gateway ([#88](https://github.com/seuros/action_mcp/issues/88)) ([6055d16](https://github.com/seuros/action_mcp/commit/6055d1682b6b4dc130888a0007f3196fb08eea32))
* pluggable session store ([#90](https://github.com/seuros/action_mcp/issues/90)) ([42a6ea0](https://github.com/seuros/action_mcp/commit/42a6ea0a16a3ce6c488f55e95a5ba69c4d286922))

## [0.51.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.13...action_mcp/v0.51.0) (2025-06-05)


### Features

* refactor client with new architecture ([#86](https://github.com/seuros/action_mcp/issues/86)) ([465bdb1](https://github.com/seuros/action_mcp/commit/465bdb1d8b782858ccbb674db6f7f2bfc0320a8f))

## [0.50.13](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.12...action_mcp/v0.50.13) (2025-05-17)


### Bug Fixes

* action_mcp:config has wrong namespace ([3363d12](https://github.com/seuros/action_mcp/commit/3363d12042628789fcbac8fa7554d650545b493d))

## [0.50.12](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.11...action_mcp/v0.50.12) (2025-05-16)


### Bug Fixes

* correct rendering ([e830ade](https://github.com/seuros/action_mcp/commit/e830ade77a9580d1810510be0253d475e08b215e))

## [0.50.11](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.10...action_mcp/v0.50.11) (2025-05-15)


### Bug Fixes

* add test for tool generator ([#81](https://github.com/seuros/action_mcp/issues/81)) ([04b3cb2](https://github.com/seuros/action_mcp/commit/04b3cb26e07ad3b99f1aa73131cca971ea71d2f4))

## [0.50.10](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.9...action_mcp/v0.50.10) (2025-05-15)


### Bug Fixes

* update handle_common_methods to return JSON-RPC response and enhance ping tests ([f1c314d](https://github.com/seuros/action_mcp/commit/f1c314d6b3ff67ca738e49275abea76d8b62b82b))

## [0.50.9](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.8...action_mcp/v0.50.9) (2025-05-15)


### Bug Fixes

* Remove legacy test and streamline JSON response logic ([#78](https://github.com/seuros/action_mcp/issues/78)) ([5c9549a](https://github.com/seuros/action_mcp/commit/5c9549a024fefbfa99cdaed80a798c56054047d5))

## [0.50.8](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.7...action_mcp/v0.50.8) (2025-05-15)


### Bug Fixes

* remove rogue feature, not experiemental anymore ([#76](https://github.com/seuros/action_mcp/issues/76)) ([303e02e](https://github.com/seuros/action_mcp/commit/303e02efbc7313d93604d5b0cd20f5b1c6de5ab5))

## [0.50.7](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.6...action_mcp/v0.50.7) (2025-05-15)


### Bug Fixes

* refactoring jsonrpc handler ([#74](https://github.com/seuros/action_mcp/issues/74)) ([021477b](https://github.com/seuros/action_mcp/commit/021477b220f3877138d9ecfad1710cc777e49ed7))

## [0.50.6](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.5...action_mcp/v0.50.6) (2025-05-14)


### Bug Fixes

* restore pings, become somehow i removed them while sleep coding ([#72](https://github.com/seuros/action_mcp/issues/72)) ([99f13d0](https://github.com/seuros/action_mcp/commit/99f13d01311c3bcbef831bd90e764e93379841f4))

## [0.50.5](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.4...action_mcp/v0.50.5) (2025-05-14)


### Bug Fixes

* add annotations to content and client ([#68](https://github.com/seuros/action_mcp/issues/68)) ([84b7493](https://github.com/seuros/action_mcp/commit/84b7493f2d4313a91e2c868da5fed85c0b21eef7))
* add paginations for client ([#70](https://github.com/seuros/action_mcp/issues/70)) ([626135d](https://github.com/seuros/action_mcp/commit/626135d642775c6f41d0a494deb5a62dfe698958))
* support clients powered by vibes, not documentation ([#71](https://github.com/seuros/action_mcp/issues/71)) ([f46f5c3](https://github.com/seuros/action_mcp/commit/f46f5c3a42c8a99f20c375ef7a123a01ef5ca649))

## [0.50.4](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.3...action_mcp/v0.50.4) (2025-05-14)


### Bug Fixes

* fix post method not get ([9194de0](https://github.com/seuros/action_mcp/commit/9194de022b44a5d3ab74d2fbc1e26a6fefea083e))

## [0.50.3](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.2...action_mcp/v0.50.3) (2025-05-14)


### Bug Fixes

* don't ask for sse for clients that don't support it ([#66](https://github.com/seuros/action_mcp/issues/66)) ([ac59ca4](https://github.com/seuros/action_mcp/commit/ac59ca491a25c89561dbc8c3c9ae27fccfa00363))
* fix streaming answer ([#63](https://github.com/seuros/action_mcp/issues/63)) ([2fed687](https://github.com/seuros/action_mcp/commit/2fed6874a72f79444c2a01e34cf510c814f6076f))
* merge controllers , we need just one now ([#65](https://github.com/seuros/action_mcp/issues/65)) ([c89e538](https://github.com/seuros/action_mcp/commit/c89e538c7154330b11296ba27809303ae6e19a24))

## [0.50.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.1...action_mcp/v0.50.2) (2025-05-14)


### Bug Fixes

* clean up , start using data object, test instrumentation ([#61](https://github.com/seuros/action_mcp/issues/61)) ([2208ca7](https://github.com/seuros/action_mcp/commit/2208ca7b8ece747aae05e887fba069cb922b114b))

## [0.50.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.50.0...action_mcp/v0.50.1) (2025-05-13)


### Bug Fixes

* Make ActionMCP.server return a Rack-compatible application ([#59](https://github.com/seuros/action_mcp/issues/59)) ([f1e60c4](https://github.com/seuros/action_mcp/commit/f1e60c433e6892841300337b41c99363739b0c58))

## [0.50.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.33.0...action_mcp/v0.50.0) (2025-05-13)


### Features

* remove stdio transport ([#56](https://github.com/seuros/action_mcp/issues/56)) ([bc84bae](https://github.com/seuros/action_mcp/commit/bc84bae9f76b7dabd5b8819a36269ad8e24a4056))
* Remove support for 2023-11-05 MCP spec ([#58](https://github.com/seuros/action_mcp/issues/58)) ([f1ab6ad](https://github.com/seuros/action_mcp/commit/f1ab6adc6a290f2b5cef7ea9b9c2b0d749055067))

## [0.33.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.32.1...action_mcp/v0.33.0) (2025-05-12)


### Features

* drop action_cable dependency ([#53](https://github.com/seuros/action_mcp/issues/53)) ([d9df2db](https://github.com/seuros/action_mcp/commit/d9df2db1a35093cb2a146300b2d616fd2314a80b))

## [0.32.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.32.0...action_mcp/v0.32.1) (2025-05-12)


### Bug Fixes

* extract ActionMCP into standalone rack app (mcp.ru) ([#51](https://github.com/seuros/action_mcp/issues/51)) ([c764955](https://github.com/seuros/action_mcp/commit/c764955e103a689775b8a9c934406d7ca5ca6342))

## [0.32.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.31.1...action_mcp/v0.32.0) (2025-04-20)


### Features

* improve error‑handling & tests, bump PG image, revert jsonrpc‑rails dep ([fb53bed](https://github.com/seuros/action_mcp/commit/fb53bedc6158b58a73e2efcf70d0597824f9d7d0))
* **test_helper:** add namespaced assertions (assert_mcp_*) ([2e2280c](https://github.com/seuros/action_mcp/commit/2e2280cbb66c55e91c877c21c96269a621b25462))


### Bug Fixes

* Removed `server` attr_accessor and replaced it with `delegate` to `ActionMCP::Server`. ([b8f8441](https://github.com/seuros/action_mcp/commit/b8f844191152ddb47c51f76192faf6d1270f4708))

## [0.31.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.31.0...action_mcp/v0.31.1) (2025-04-14)


### Bug Fixes

* remove session that never received a handshake or protocol negoc… ([3ba4a34](https://github.com/seuros/action_mcp/commit/3ba4a341457dbb03f0302378e4fd36bb58633500))
* remove session that never received a handshake or protocol negociation ([72268a3](https://github.com/seuros/action_mcp/commit/72268a36adeba075b0f4c165352f69eea6de3c04))

## [0.31.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.30.1...action_mcp/v0.31.0) (2025-04-14)


### Features

* Added a filter_jsonrpc_params method to filter JSON-RPC paramet… ([9bc4ed3](https://github.com/seuros/action_mcp/commit/9bc4ed310a3a3488e742c7a2679a9f43e9a6d157))
* Added a filter_jsonrpc_params method to filter JSON-RPC parameters, allowing only valid keys ('jsonrpc', 'method', 'params', 'id', 'result', 'error'). This change aims to prevent unexpected parameters from being passed to the json_rpc_handler.call method. ([cbb9b61](https://github.com/seuros/action_mcp/commit/cbb9b617dab284139c98edad46273262a6ad8693))

## [0.30.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.30.0...action_mcp/v0.30.1) (2025-04-11)


### Bug Fixes

* Fix data setter to handle both string and hash/array inputs ([ed9559f](https://github.com/seuros/action_mcp/commit/ed9559fd26f7304db713a103b48805f126ef0852))
* Fix data setter to handle both string and hash/array inputs ([e8b3bea](https://github.com/seuros/action_mcp/commit/e8b3bead81461e3cc6c56ff40abd226d39bc06e1))

## [0.30.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.29.0...action_mcp/v0.30.0) (2025-03-27)


### Features

* add jsonrpc-rails dependency to the gemspec ([8ee57b7](https://github.com/seuros/action_mcp/commit/8ee57b7cf45249eb48dabf4e8fef1084769b6f0e))
* add new transport options to configuration with default values ([8ee57b7](https://github.com/seuros/action_mcp/commit/8ee57b7cf45249eb48dabf4e8fef1084769b6f0e))
* implement unified MCP endpoint for 2025-03-26 spec with SSE sup… ([8854ad6](https://github.com/seuros/action_mcp/commit/8854ad6d33531015855b4a5fc261685c4deda05b))
* implement unified MCP endpoint for 2025-03-26 spec with SSE support and session management ([8ee57b7](https://github.com/seuros/action_mcp/commit/8ee57b7cf45249eb48dabf4e8fef1084769b6f0e))


### Bug Fixes

* send proper ping ([caf1b04](https://github.com/seuros/action_mcp/commit/caf1b04827bb1517461d346c6aec39e7ddc562de))

## [0.29.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.28.0...action_mcp/v0.29.0) (2025-03-25)


### Features

* improve SSE heartbeat management with thread-safe handling and error logging ([1812fb6](https://github.com/seuros/action_mcp/commit/1812fb6a850c82428c9c54021a3fec3852a86b34))

## [0.28.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.27.0...action_mcp/v0.28.0) (2025-03-25)


### Features

* enhance MCP configuration handling with improved profile management and error handling ([1ab8731](https://github.com/seuros/action_mcp/commit/1ab87311747759751ad31667cfc5d93b2454905a))

## [0.27.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.26.0...action_mcp/v0.27.0) (2025-03-25)


### Features

* update SSE client to require Faraday gem version 2.0 or higher ([9ba3581](https://github.com/seuros/action_mcp/commit/9ba3581b6de8e06eacce83dbf539f0f47b083f9a))

## [0.26.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.25.0...action_mcp/v0.26.0) (2025-03-25)


### Features

* add MCP configuration file and enhance configuration attributes ([604834f](https://github.com/seuros/action_mcp/commit/604834f3ffe855b92e517c58e5c9e33685ed3c79))
* implement profile management with rake tasks and configuration options ([d6227c7](https://github.com/seuros/action_mcp/commit/d6227c7f59642a754b7097479e4881e392e2f304))
* implement profile management with rake tasks and configuration options ([3a72db1](https://github.com/seuros/action_mcp/commit/3a72db12d0f4b8985438d86ba515ab3a3767b06d))

## [0.25.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.24.0...action_mcp/v0.25.0) (2025-03-25)


### Features

* enhance SSEController with connection timeout and heartbeat management ([fba691a](https://github.com/seuros/action_mcp/commit/fba691a6b3a2ca828ab0f4aa518f2badc772cb03))
* remove message_text column from action_mcp_session_messages and update related logic ([1f90fc3](https://github.com/seuros/action_mcp/commit/1f90fc38b157f96938153f93daa120caf324a324))
* update cache_key method to use mcp_session.session_key ([17266d4](https://github.com/seuros/action_mcp/commit/17266d45e9ebe450d1605aa630332c56343d6344))

## [0.24.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.23.0...action_mcp/v0.24.0) (2025-03-24)


### Features

* refactor initialization in collection-related classes to use provided data ([32dd186](https://github.com/seuros/action_mcp/commit/32dd186dab3934e6902b88159209c0f6bce8bd38))

## [0.23.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.22.0...action_mcp/v0.23.0) (2025-03-24)


### Features

* ack all requests ([56cfb78](https://github.com/seuros/action_mcp/commit/56cfb78202dc3e89da9f251542a7c87ad35f2fa3))
* refactor collections to inherit from base Collection class ([7e6a50a](https://github.com/seuros/action_mcp/commit/7e6a50a57063c4173a60e0270ba5c6cdadc3b1bd))

## [0.22.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.21.0...action_mcp/v0.22.0) (2025-03-24)


### Features

* add Catalog, Blueprint, PromptBook, and Toolbox classes for resource management ([a01c10a](https://github.com/seuros/action_mcp/commit/a01c10a43a7aa2e0c9efa19801ce436491a0ca27))
* add StdioClient and SSEClient classes for handling STDIO and SSE transports ([e6a2a6c](https://github.com/seuros/action_mcp/commit/e6a2a6c4175a4837f5c7e50b0d41f02efd5df552))
* add Toolbox, Catalog, Blueprint, and PromptBook test cases and enhance Toolbox hash representation methods ([fef9aef](https://github.com/seuros/action_mcp/commit/fef9aeff88b38e89fbbc763d8b29b45d7d414ccb))
* enhance SSEClient initialization and add connection status check ([c4a6bfe](https://github.com/seuros/action_mcp/commit/c4a6bfe0e61b44e313594218ac3d1adb655d0e88))
* implement lazy loading for blueprints, catalog, and prompt book with client support ([368b755](https://github.com/seuros/action_mcp/commit/368b75516238486ecca6c669be2cbd1360a6503e))
* introduce ActionMCP client structure and add new client capabilities ([8232964](https://github.com/seuros/action_mcp/commit/8232964ef00bfe54fdb31b749e63d5f09f737441))
* refactor initialization of client-related classes ([afd62e5](https://github.com/seuros/action_mcp/commit/afd62e5ed4ea732153c03c958c89d41f161f90c3))
* refactor JSON-RPC handler and enhance session management ([6cb700f](https://github.com/seuros/action_mcp/commit/6cb700f272219a90b08f715e06f609a2014488e5))
* refactor resource and blueprint methods to use 'all' for consistency ([d5ce076](https://github.com/seuros/action_mcp/commit/d5ce076b67dca2b9c9e69548a58d4b356228acff))
* refactor resource initialization and enhance collection management in Blueprint, Catalog, and Toolbox ([7b0d978](https://github.com/seuros/action_mcp/commit/7b0d978eafe51fc247959ba02ad4a4e284886b6b))
* remove faraday as dependency ([e6a2a6c](https://github.com/seuros/action_mcp/commit/e6a2a6c4175a4837f5c7e50b0d41f02efd5df552))

## [0.21.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.20.0...action_mcp/v0.21.0) (2025-03-23)


### Features

* implement JsonRpcClientHandler and JsonRpcServerHandler for han… ([d82c7c5](https://github.com/seuros/action_mcp/commit/d82c7c57b01f837f6661f88269c627bd8ebcfdfc))
* implement JsonRpcClientHandler and JsonRpcServerHandler for handling client and server methods ([176838a](https://github.com/seuros/action_mcp/commit/176838aa4050a28813cd85aae7584b64ae23d6c0))

## [0.20.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.19.1...action_mcp/v0.20.0) (2025-03-23)


### Features

* add type parameter to argument method for prompts to allow compatibility with ActiveModel ([60be136](https://github.com/seuros/action_mcp/commit/60be13635f411a34f62c5ce1ca296bc9d3c4a6a8))
* implement BaseResponse class and refactor PromptResponse and ToolResponse to inherit from it ([fbb243a](https://github.com/seuros/action_mcp/commit/fbb243abc3297ca4db5f8bf6d24378e9a5f749ef))

## [0.19.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.19.0...action_mcp/v0.19.1) (2025-03-23)


### Bug Fixes

* add success and error methods to prompt_response to mirror ActiveLLM and Trailblazer::Operation ([bb8938e](https://github.com/seuros/action_mcp/commit/bb8938e68ec8deb24d7489474f0acb20fde140f2))

## [0.19.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.18.0...action_mcp/v0.19.0) (2025-03-22)


### Features

* add success and error methods to tool_response to mirror ActiveLLM and Trailblazer::Operation ([427a0f3](https://github.com/seuros/action_mcp/commit/427a0f391fd28d271f992a2419e87751214585fd))

## [0.18.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.17.0...action_mcp/v0.18.0) (2025-03-22)


### Features

* add URI ambiguity checker; implement method to determine potential conflicts between URI patterns ([5b9c2a2](https://github.com/seuros/action_mcp/commit/5b9c2a2d4afdeff93ba0f02afab7a3947dbe3e02))
* enhance resource output; include URI template in resource description display ([3761553](https://github.com/seuros/action_mcp/commit/3761553bb3e8551f20f819cc638968053c8ee5a2))
* refactor message handling; set message_text to nil for JSON payloads ([925237f](https://github.com/seuros/action_mcp/commit/925237f025e527ffb4f5666d98fcca3056a6cae1))

## [0.17.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.16.0...action_mcp/v0.17.0) (2025-03-21)


### Features

* enhance resource template handling; add mime type test and refactor resolve method to call ([d2df85a](https://github.com/seuros/action_mcp/commit/d2df85ac396bc164bfcf8f76c598f829c85e0397))
* fix logging and runtime tracking, add tests for Resource, NTS: should stop pushing code while sleepy ([7eea782](https://github.com/seuros/action_mcp/commit/7eea7828e8a3e38813c462af991c7b93736caa9a))

## [0.16.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.15.0...action_mcp/v0.16.0) (2025-03-20)


### Features

* add callback and instrumentation support for resource templates; enhance logging capabilities ([da33db8](https://github.com/seuros/action_mcp/commit/da33db8805d8c45ce335df6356d7861b3f53a799))
* add integration tests for resource template callbacks; ensure correct logging order ([7bc0f38](https://github.com/seuros/action_mcp/commit/7bc0f3854531a4a489d756486a3b883d93f868ba))
* refactor error handling and improve code consistency ([d4fc8ea](https://github.com/seuros/action_mcp/commit/d4fc8eaf4ecc3b16d5138271b5188218c040ccd3))

## [0.15.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.14.0...action_mcp/v0.15.0) (2025-03-16)


### Features

* refactor order and product fetching methods to use find_by; add SamplingRequest class for managing AI interactions ([769fb90](https://github.com/seuros/action_mcp/commit/769fb90e3301e69901ef82cab0923f5a7ddc2f0c))
* rename fetch method to resolve in resource templates for clarity; update related references ([37d1a6d](https://github.com/seuros/action_mcp/commit/37d1a6d13388c92c9f69e436670245e3f12d0ecb))

## [0.14.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.13.0...action_mcp/v0.14.0) (2025-03-16)


### Features

* enhance test coverage for tools and prompts; update execution methods and assertions for consistency ([e2b0937](https://github.com/seuros/action_mcp/commit/e2b0937a4be8e75b4a0b278846fd29989ef1f7e2))

## [0.13.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.12.0...action_mcp/v0.13.0) (2025-03-16)


### Features

* add notifications module for client resource updates and logging; refactor transport handler to include notifications ([dd6a8e3](https://github.com/seuros/action_mcp/commit/dd6a8e363ccf97705d42a005e84ab3aadae8aec4))

## [0.12.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.11.0...action_mcp/v0.12.0) (2025-03-16)


### Features

* add is_error attribute to PromptResponse class; update JSON-RPC handler to improve error response handling ([1871060](https://github.com/seuros/action_mcp/commit/18710605d7a7723704c13931e2054c54984f3114))

## [0.11.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.10.0...action_mcp/v0.11.0) (2025-03-16)


### Features

* improve error handling and response structure in tools and prompts; add tests for tool and prompt calls ([b6e23e9](https://github.com/seuros/action_mcp/commit/b6e23e99cc89f4560698a54a2e97693e650e3047))

## [0.10.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.9.0...action_mcp/v0.10.0) (2025-03-16)


### Features

* add PromptResponse and ToolResponse classes with enhanced functionality; include tests for message handling and response structure ([c9e2976](https://github.com/seuros/action_mcp/commit/c9e2976537b5a5f9b3db597534be867148344196))
* enhance error handling in prompts; update response structure for better error reporting and validation feedback ([46d9bae](https://github.com/seuros/action_mcp/commit/46d9bae8600f6ecd64a79617ba01ffea596ddb41))

## [0.9.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.8.0...action_mcp/v0.9.0) (2025-03-16)


### Features

* add ActionMCP session management with subscriptions and resources; include database migrations and model definitions ([f80cab9](https://github.com/seuros/action_mcp/commit/f80cab9ca449f883e1b3a2d09c7c3e8f32636597))
* implement ToolResponse class for managing tool execution results and error handling; refactor render method in tools ([617bcd6](https://github.com/seuros/action_mcp/commit/617bcd69e4fec9bc764eb40325bf0740985f3172))
* rename 'call' method to 'perform' in prompt classes; add CarbonFootprintAssessmentPrompt and GreetingPrompt classes with detailed user interactions ([38f4ed1](https://github.com/seuros/action_mcp/commit/38f4ed18c9f8d2cbc626bf97ed8bad27fa1b9632))

## [0.8.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.7.2...action_mcp/v0.8.0) (2025-03-15)


### Features

* add caching mechanism ([22fbbc0](https://github.com/seuros/action_mcp/commit/22fbbc0a660f928cbcd99cca198cdfa4796bf219))
* update cable configuration and add solid_cable support; enhance session handling and logging ([d29375f](https://github.com/seuros/action_mcp/commit/d29375fe501538c584c66c3bfa9ce7262b5c7147))

## [0.7.2](https://github.com/seuros/action_mcp/compare/action_mcp/v0.7.1...action_mcp/v0.7.2) (2025-03-15)


### Bug Fixes

* allow nil values in numericality validation ([3a5cde2](https://github.com/seuros/action_mcp/commit/3a5cde2694a5233608099bcddd62463f5e1868ed))
* clear registered templates before configuration and handle name conflicts ([b416b65](https://github.com/seuros/action_mcp/commit/b416b65b2989c76483b50fdc94d8368e63270685))

## [0.7.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.7.0...action_mcp/v0.7.1) (2025-03-15)


### Bug Fixes

* fix error handling and optimize SSE listener initialization ([dcf5048](https://github.com/seuros/action_mcp/commit/dcf50484e87c5b3b7c1508307ed9bbef6e5e37e1))

## [0.7.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.6.0...action_mcp/v0.7.0) (2025-03-15)


### Features

* enhance rendering and URI template validation in ActionMCP ([7b02872](https://github.com/seuros/action_mcp/commit/7b02872ee31ceb83f2e28b894b425eb355c05e91))
* update resource templates and enhance URI parsing functionality ([8937daf](https://github.com/seuros/action_mcp/commit/8937dafecf71faee6e1126684685174e1a103b52))


### Bug Fixes

* disable ping for now, it badly implemented. ([7b02872](https://github.com/seuros/action_mcp/commit/7b02872ee31ceb83f2e28b894b425eb355c05e91))

## [0.6.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.5.1...action_mcp/v0.6.0) (2025-03-15)


### Features

* add is_ping and ping_acknowledged fields to session messages ([42e3833](https://github.com/seuros/action_mcp/commit/42e383378a5fd75102733734740686e57a15443b))

## [0.5.1](https://github.com/seuros/action_mcp/compare/action_mcp/v0.5.0...action_mcp/v0.5.1) (2025-03-14)


### Bug Fixes

* add test to inheritance ([30a5303](https://github.com/seuros/action_mcp/commit/30a5303335426e58fc9240ee1bc5d9fd95a7b791))
* never trust autocomplete ([6cf13ad](https://github.com/seuros/action_mcp/commit/6cf13ad228b30426df47b0543cdf5be77eaeb11d))

## [0.5.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.4.0...action_mcp/v0.5.0) (2025-03-14)


### Features

* enhance ActionMCP configuration and add resource template tests ([2bd4429](https://github.com/seuros/action_mcp/commit/2bd44299deb5326f08a9e295bdbd237d4ae7155e))


### Bug Fixes

* update ResourceTemplate generator template ([e166ea6](https://github.com/seuros/action_mcp/commit/e166ea675e5a270e86c45f85104d8691b0ca00c3))

## [0.4.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.3.0...action_mcp/v0.4.0) (2025-03-14)


### Features

* add files to help Assistant build components ([cce5d34](https://github.com/seuros/action_mcp/commit/cce5d345404b7ab14abdd60fa9d53a98a461ffeb))
* add ResourceTemplate handling ([0423a55](https://github.com/seuros/action_mcp/commit/0423a5506d63a080c3a8f475f37d56ef532eb039))
* add test helper ([1262b80](https://github.com/seuros/action_mcp/commit/1262b8051ab4549bbc000b40368e88e1c4094f21))


### Bug Fixes

* add list_resources to the rake task ([08d52ed](https://github.com/seuros/action_mcp/commit/08d52ed90931451423356054efbcb168f066a898))

## [0.3.0](https://github.com/seuros/action_mcp/compare/action_mcp/v0.2.6...action_mcp/v0.3.0) (2025-03-13)


### Bug Fixes

* add resources handler to not crash for clients that don't respect capabilties ([bb854ad](https://github.com/seuros/action_mcp/commit/bb854ad5f3e64643aa5d5c4168c403f7f1634854))


### Code Refactoring

* move mcp class into mcp folder. ([3bad311](https://github.com/seuros/action_mcp/commit/3bad3116737f7754acb23f5a7c3e7bdb6b87e75a))

## [0.2.6](https://github.com/seuros/action_mcp/compare/action_mcp/v0.2.5...action_mcp/v0.2.6) (2025-03-12)


### Bug Fixes

* add db folder ([732c3e5](https://github.com/seuros/action_mcp/commit/732c3e5dadfd2dfe6e3dbafec9ec52fc9581b235))

## [0.2.5](https://github.com/seuros/action_mcp/compare/action_mcp/v0.2.4...action_mcp/v0.2.5) (2025-03-12)


### Features

* add enum to prompts ([7e28330](https://github.com/seuros/action_mcp/commit/7e2833000248ff4c82da41b974764af57ccd337a))
* Add Tables to track sessions and messages for future logging. ([cda6c6e](https://github.com/seuros/action_mcp/commit/cda6c6eeab5b74406e3f0cd95eecc41fc32719e7))


### Bug Fixes

* fixed redis adapter support ([e65157d](https://github.com/seuros/action_mcp/commit/e65157da0c6275c61dc4ab1cc5ab27d45484a793))
* removed timeout handling in TransportHandler ([e65157d](https://github.com/seuros/action_mcp/commit/e65157da0c6275c61dc4ab1cc5ab27d45484a793))

## [0.2.4](https://github.com/seuros/action_mcp/compare/action_mcp/v0.2.3...action_mcp/v0.2.4) (2025-03-11)


### Bug Fixes

* add missing folder to the gemspec ([f2282b9](https://github.com/seuros/action_mcp/commit/f2282b954a3a55bb7df041ca6408251a184958cb))

## [0.2.3](https://github.com/seuros/action_mcp/compare/action_mcp-v0.2.3...action_mcp/v0.2.3) (2025-03-11)


### Features

* add configuration class ([f363e8a](https://github.com/seuros/action_mcp/commit/f363e8af7e16a3d956f471188205cf8de10d2210))
* Add generators ([d146401](https://github.com/seuros/action_mcp/commit/d146401f7df5e6c646852c144c5008722f4381b1))
* extracted code from mcpangea ([3a9aad8](https://github.com/seuros/action_mcp/commit/3a9aad8e4d829c3304b12fe54b0cd4ef6cdc917b))
* Leverage action cable for inter process communicaiton ([f4e33ad](https://github.com/seuros/action_mcp/commit/f4e33ad37ef0104a76d4fc03c9e037da4288d3ef))


### Bug Fixes

* autoload ResourcesBank ([076b174](https://github.com/seuros/action_mcp/commit/076b17419ae5e90ec82877ce193a4c8b065a7e72))
* extract gem_version ([bcd72a2](https://github.com/seuros/action_mcp/commit/bcd72a26d789a44f8b4443d9ff9036f330da659e))
* release please ([cc9f243](https://github.com/seuros/action_mcp/commit/cc9f243d36dac61f67534674e90f86accf8c583e))
* remove resources handling, the implementation i had was custom made for my usage. We need more generic one. ([a7b4129](https://github.com/seuros/action_mcp/commit/a7b4129f8e2fb8a32e5d9845837b94c9525e3124))
* use multi_json ([929ef1c](https://github.com/seuros/action_mcp/commit/929ef1caf04b518c8bc69f6342822d5c77e4f001))

## [0.2.3](https://github.com/seuros/action_mcp/compare/v0.2.0...v0.2.3) (2025-03-11)


### Features

* extracted code from mcpangea ([3a9aad8](https://github.com/seuros/action_mcp/commit/3a9aad8e4d829c3304b12fe54b0cd4ef6cdc917b))
* Leverage action cable for inter process communicaiton ([f4e33ad](https://github.com/seuros/action_mcp/commit/f4e33ad37ef0104a76d4fc03c9e037da4288d3ef))


### Bug Fixes

* release please ([cc9f243](https://github.com/seuros/action_mcp/commit/cc9f243d36dac61f67534674e90f86accf8c583e))
* remove resources handling, the implementation i had was custom made for my usage. We need more generic one. ([a7b4129](https://github.com/seuros/action_mcp/commit/a7b4129f8e2fb8a32e5d9845837b94c9525e3124))
