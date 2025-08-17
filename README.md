# blizzard_utils_extended

一个简单的 Move package 扩展，用于处理 Blizzard 协议的 StakedWal 操作。

## 功能

**process_staked_wal_vector**: 将 StakedWal 向量转换为可用的 WAL 代币

- 自动检测哪些 StakedWal 可以提前提取
- 将可提取的 WAL 合并成一个代币对象
- 将不可提取的 StakedWal 转移给调用者

## 使用方法

```move
use blizzard_utils_extended::staked_wal_processor::process_staked_wal_vector;

// 处理 StakedWal 向量，获得 WAL 代币
let wal_coins = process_staked_wal_vector(
    &mut staking,
    staked_wal_vector,
    ctx
);

// 现在你可以使用这个 WAL 代币了！
```

## 部署

```bash
sui move build
sui client publish --gas-budget 100000000
```

## 许可证

MIT License
