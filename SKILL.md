# Binance Portfolio Margin (统一账户) Skill

Binance Portfolio Margin API 用于统一账户的交易和账户管理。支持 U本位合约 (UM)、币本位合约 (CM) 和杠杆 (Margin) 的统一保证金管理。

## 基本信息

| 配置项 | 值 |
|--------|-----|
| Base URL | `https://papi.binance.com` |
| Testnet URL | `https://testnet.binancefuture.com` |
| IP 限频 | 6000/min |
| 下单限频 | 1200/min |
| 签名方式 | HMAC SHA256 / RSA |

## 环境变量

```bash
BINANCE_API_KEY=your_api_key
BINANCE_API_SECRET=your_api_secret
```

## 签名生成

所有 TRADE 和 USER_DATA 端点需要签名：

```bash
# 1. 构造参数字符串
params="symbol=BTCUSDT&side=BUY&type=LIMIT&timeInForce=GTC&quantity=1&price=50000&timestamp=$(date +%s000)"

# 2. 生成签名
signature=$(echo -n "$params" | openssl dgst -sha256 -hmac "$BINANCE_API_SECRET" | cut -d' ' -f2)

# 3. 发送请求
curl -H "X-MBX-APIKEY: $BINANCE_API_KEY" \
  "https://papi.binance.com/papi/v1/um/order?${params}&signature=${signature}"
```

## 核心端点

### 账户类 (Account)

| 端点 | 方法 | 权重 | 描述 |
|------|------|------|------|
| `/papi/v1/account` | GET | 20 | 查询账户信息 (uniMMR, accountEquity, accountStatus) |
| `/papi/v1/balance` | GET | 20 | 查询资产余额 |
| `/papi/v1/um/account` | GET | 5 | UM 账户详情 |
| `/papi/v1/cm/account` | GET | 5 | CM 账户详情 |
| `/papi/v1/um/positionRisk` | GET | 5 | UM 持仓风险 |
| `/papi/v1/cm/positionRisk` | GET | 5 | CM 持仓风险 |

### 交易类 (Trade)

| 端点 | 方法 | 权重 | 描述 |
|------|------|------|------|
| `/papi/v1/um/order` | POST | 1 | UM 下单 |
| `/papi/v1/um/order` | DELETE | 1 | UM 撤单 |
| `/papi/v1/um/allOpenOrders` | DELETE | 1 | UM 撤销所有挂单 |
| `/papi/v1/um/openOrders` | GET | 1 | UM 查询挂单 |
| `/papi/v1/cm/order` | POST | 1 | CM 下单 |
| `/papi/v1/cm/order` | DELETE | 1 | CM 撤单 |
| `/papi/v1/margin/order` | POST | 1 | Margin 下单 |

### 划转类 (Transfer)

| 端点 | 方法 | 描述 |
|------|------|------|
| `/papi/v1/um/asset/transfer` | POST | UM 划转 |
| `/papi/v1/cm/asset/transfer` | POST | CM 划转 |
| `/papi/v1/margin/asset/transfer` | POST | Margin 划转 |
| `/papi/v1/auto-collection` | POST | 自动归集 |

## 下单参数

### UM 下单 (POST /papi/v1/um/order)

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| symbol | STRING | YES | 交易对 (如 BTCUSDT) |
| side | ENUM | YES | BUY / SELL |
| positionSide | ENUM | NO | BOTH / LONG / SHORT (对冲模式必填) |
| type | ENUM | YES | LIMIT / MARKET |
| timeInForce | ENUM | NO | GTC / IOC / FOK / GTD |
| quantity | DECIMAL | NO | 数量 |
| price | DECIMAL | NO | 价格 (LIMIT 必填) |
| reduceOnly | STRING | NO | "true" / "false" |
| newClientOrderId | STRING | NO | 自定义订单 ID |
| timestamp | LONG | YES | 时间戳 |

### 订单类型额外参数

| Type | 额外必填参数 |
|------|-------------|
| LIMIT | timeInForce, quantity, price |
| MARKET | quantity |
| STOP | quantity, price, stopPrice |
| TAKE_PROFIT | quantity, price, stopPrice |

## 响应示例

### 账户信息 (/papi/v1/account)

```json
{
  "uniMMR": "5167.92171923",          // 统一维持保证金率
  "accountEquity": "122607.35137903",  // 账户权益 (USD)
  "actualEquity": "73.47428058",       // 实际权益
  "accountInitialMargin": "23.72469206",
  "accountMaintMargin": "23.72469206", // 维持保证金
  "accountStatus": "NORMAL",           // NORMAL/MARGIN_CALL/REDUCE_ONLY/FORCE_LIQUIDATION
  "virtualMaxWithdrawAmount": "1627523.32459208",
  "totalAvailableBalance": "",
  "totalMarginOpenLoss": "",
  "updateTime": 1657707212154
}
```

### 资产余额 (/papi/v1/balance)

```json
[{
  "asset": "USDT",
  "totalWalletBalance": "122607.35137903",
  "crossMarginAsset": "92.27530794",
  "crossMarginBorrowed": "10.00000000",
  "crossMarginFree": "100.00000000",
  "crossMarginInterest": "0.72469206",
  "crossMarginLocked": "3.00000000",
  "umWalletBalance": "0.00000000",
  "umUnrealizedPNL": "23.72469206",
  "cmWalletBalance": "23.72469206",
  "cmUnrealizedPNL": "",
  "updateTime": 1617939110373,
  "negativeBalance": "0"
}]
```

### 下单响应

```json
{
  "clientOrderId": "testOrder",
  "cumQty": "0",
  "cumQuote": "0",
  "executedQty": "0",
  "orderId": 22542179,
  "avgPrice": "0.00000",
  "origQty": "10",
  "price": "0",
  "reduceOnly": false,
  "side": "BUY",
  "positionSide": "SHORT",
  "status": "NEW",
  "symbol": "BTCUSDT",
  "timeInForce": "GTC",
  "type": "MARKET",
  "selfTradePreventionMode": "NONE",
  "updateTime": 1566818724722
}
```

## 账户状态

| 状态 | 说明 |
|------|------|
| NORMAL | 正常 |
| MARGIN_CALL | 追加保证金 |
| SUPPLY_MARGIN | 补充保证金 |
| REDUCE_ONLY | 仅减仓 |
| ACTIVE_LIQUIDATION | 主动清算中 |
| FORCE_LIQUIDATION | 强制清算中 |
| BANKRUPTED | 破产 |

## HTTP 错误处理

| 状态码 | 含义 | 处理方式 |
|--------|------|----------|
| 429 | 超过限频 | 退避等待，不要继续请求 |
| 418 | IP 被封 | 等待解封 (2分钟到3天) |
| 503 + "Unknown error..." | 执行状态未知 | 查询订单确认，不要直接重试 |
| 503 + "Service Unavailable" | 服务不可用 | 指数退避重试 |
| -1008 | 系统过载 | 减少并发，平仓单豁免 |

## 常用脚本示例

### 查询账户

```bash
#!/bin/bash
ts=$(date +%s000)
params="timestamp=$ts"
sig=$(echo -n "$params" | openssl dgst -sha256 -hmac "$BINANCE_API_SECRET" | cut -d' ' -f2)
curl -s -H "X-MBX-APIKEY: $BINANCE_API_KEY" \
  "https://papi.binance.com/papi/v1/account?${params}&signature=${sig}" | jq .
```

### 查询余额

```bash
#!/bin/bash
ts=$(date +%s000)
params="timestamp=$ts"
sig=$(echo -n "$params" | openssl dgst -sha256 -hmac "$BINANCE_API_SECRET" | cut -d' ' -f2)
curl -s -H "X-MBX-APIKEY: $BINANCE_API_KEY" \
  "https://papi.binance.com/papi/v1/balance?${params}&signature=${sig}" | jq .
```

### UM 市价下单

```bash
#!/bin/bash
ts=$(date +%s000)
params="symbol=BTCUSDT&side=BUY&type=MARKET&quantity=0.001&timestamp=$ts"
sig=$(echo -n "$params" | openssl dgst -sha256 -hmac "$BINANCE_API_SECRET" | cut -d' ' -f2)
curl -s -H "X-MBX-APIKEY: $BINANCE_API_KEY" -X POST \
  "https://papi.binance.com/papi/v1/um/order?${params}&signature=${sig}" | jq .
```

### UM 限价下单

```bash
#!/bin/bash
ts=$(date +%s000)
params="symbol=BTCUSDT&side=BUY&type=LIMIT&timeInForce=GTC&quantity=0.001&price=50000&timestamp=$ts"
sig=$(echo -n "$params" | openssl dgst -sha256 -hmac "$BINANCE_API_SECRET" | cut -d' ' -f2)
curl -s -H "X-MBX-APIKEY: $BINANCE_API_KEY" -X POST \
  "https://papi.binance.com/papi/v1/um/order?${params}&signature=${sig}" | jq .
```

### 撤销订单

```bash
#!/bin/bash
ts=$(date +%s000)
params="symbol=BTCUSDT&orderId=12345678&timestamp=$ts"
sig=$(echo -n "$params" | openssl dgst -sha256 -hmac "$BINANCE_API_SECRET" | cut -d' ' -f2)
curl -s -H "X-MBX-APIKEY: $BINANCE_API_KEY" -X DELETE \
  "https://papi.binance.com/papi/v1/um/order?${params}&signature=${sig}" | jq .
```

## 注意事项

1. **时间同步**: timestamp 必须在服务器时间 ±5秒内 (可通过 recvWindow 调整，最大 60秒)
2. **对冲模式**: 使用 positionSide=LONG/SHORT，单向模式使用 BOTH
3. **仅减仓**: reduceOnly=true 只能减少持仓，不能开新仓
4. **自成交保护**: selfTradePreventionMode 可设置 NONE/EXPIRE_TAKER/EXPIRE_MAKER/EXPIRE_BOTH
5. **IP 限制**: 建议使用 WebSocket 获取实时数据，减少 REST API 调用

## 参考链接

- [官方文档](https://developers.binance.com/docs/derivatives/portfolio-margin/general-info)
- [错误代码](https://developers.binance.com/docs/derivatives/portfolio-margin/error-code)
- [WebSocket Streams](https://developers.binance.com/docs/derivatives/portfolio-margin/user-data-streams)
