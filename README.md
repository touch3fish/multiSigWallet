# MultiSigWallet

基于 Foundry 的以太坊多签钱包合约。多个所有者共同管理钱包资金：任意所有者可以提交交易，达到确认门槛后才能执行。

合约源码：[`src/multiSigWallet.sol`](src/multiSigWallet.sol)

## 功能

- 部署时指定所有者列表和确认门槛
- 接收 ETH，并记录存款事件
- 所有者提交、确认、撤销确认交易
- 确认数达到门槛后，由所有者执行交易
- 查询所有者、门槛、交易详情、确认状态和钱包余额
- 所有者可直接添加/移除所有者，以及修改确认门槛

## 工作流程

1. 部署合约，传入所有者地址和所需确认数。
2. 向合约转入 ETH。
3. 所有者调用 `submitTransaction` 提交目标地址、金额和 calldata。
4. 其他所有者调用 `confirmTransaction` 确认。
5. 确认数达到 `numConfirmationsRequired` 后，所有者调用 `executeTransaction` 执行。

执行前，确认人可以调用 `revokeConfirmation` 撤销自己的确认。

## 合约接口

### 管理

| 函数 | 说明 |
| --- | --- |
| `addOwner(address)` | 添加所有者 |
| `removeOwner(address)` | 移除所有者，剩余人数不能低于当前门槛 |
| `changeThreshold(uint256)` | 修改确认门槛 |

### 交易

| 函数 | 说明 |
| --- | --- |
| `submitTransaction(address,uint256,bytes)` | 提交一笔待确认交易 |
| `confirmTransaction(uint256)` | 确认交易 |
| `revokeConfirmation(uint256)` | 撤销自己的确认 |
| `executeTransaction(uint256)` | 确认数足够后执行交易 |

### 查询

| 函数 | 说明 |
| --- | --- |
| `getOwners()` | 返回所有者列表 |
| `getOwnersCount()` | 返回所有者数量 |
| `getThreshold()` | 返回确认门槛 |
| `getTransaction(uint256)` | 返回交易详情 |
| `getTransactionCount()` | 返回交易数量 |
| `getConfirmationsCount(uint256)` | 返回某笔交易的确认数 |
| `isTransactionConfirmed(uint256,address)` | 查询某所有者是否已确认 |
| `canExecute(uint256)` | 查询交易是否可以执行 |
| `getBalance()` | 返回钱包 ETH 余额 |

## 使用

需要先安装 [Foundry](https://book.getfoundry.sh/getting-started/installation)。

```shell
git clone --recurse-submodules https://github.com/touch3fish/multiSigWallet.git
cd multiSigWallet
forge build
```

如果已经克隆仓库，可以补拉依赖：

```shell
git submodule update --init --recursive
```

### 编译

```shell
forge build
```

### 测试

```shell
forge test
```

### 部署

构造函数参数为所有者地址数组和确认门槛，例如 3 个所有者、至少 2 人确认：

```shell
forge create src/multiSigWallet.sol:MultiSigWallet \
  --rpc-url <your_rpc_url> \
  --private-key <your_private_key> \
  --constructor-args "[0xOwner1,0xOwner2,0xOwner3]" 2
```

### 前端

前端位于 `frontend/`，基于 Next.js、Tailwind CSS 和 Ethers.js，可连接 MetaMask 管理已部署的多签钱包。

```shell
cd frontend
cp env.example .env.local
npm install
npm run dev
```

启动后打开 [http://localhost:3000](http://localhost:3000)。部署合约后，把地址填入 `.env.local` 对应网络变量，或在页面中手动输入合约地址。

本地开发可先启动 Anvil：

```shell
anvil
```

## 目录结构

```text
src/multiSigWallet.sol   多签钱包合约
frontend/                Next.js 前端
foundry.toml             Foundry 配置
lib/forge-std            Foundry 标准库
```

## 许可证

MIT
