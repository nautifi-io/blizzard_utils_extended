module blizzard_utils_extended::staked_wal_processor {
    use std::vector;
    use sui::transfer;
    use sui::tx_context::{Self, TxContext};
    use sui::coin::{Self, Coin};
    
    // 引入必要的类型 - 这些地址需要根据实际部署情况调整
    use 0xfdc88f7d7cf30afab2f82e8380d11ee8f70efb90e863d1de8616fae1bb09ea77::staking::{Self, Staking};
    use 0xfdc88f7d7cf30afab2f82e8380d11ee8f70efb90e863d1de8616fae1bb09ea77::staked_wal::StakedWal;
    use 0x356a26eb9e012a68958082340d4c4116e7f55615cf27affcff209cf0ae544f59::wal::WAL;

    /// 处理 StakedWal 向量，返回合并后的 WAL 代币
    /// 如果某些 StakedWal 不能提前提取，会将它们转移给调用者
    public fun process_staked_wal_vector(
        staking: &mut Staking,
        staked_wal_vector: vector<StakedWal>,
        ctx: &mut TxContext
    ): Coin<WAL> {
        let total_wal = coin::zero<WAL>(ctx);
        let i = 0;
        let len = vector::length(&staked_wal_vector);
        
        while (i < len) {
            let staked_wal = vector::pop_back(&mut staked_wal_vector);
            
            if (staking::can_withdraw_staked_wal_early(staking, &staked_wal)) {
                // 可以提前提取，直接提取 WAL 并合并
                let extracted_wal = staking::withdraw_stake(staking, staked_wal, ctx);
                coin::join(&mut total_wal, extracted_wal);
            } else {
                // 不能提前提取，转移 StakedWal 给当前用户
                transfer::public_transfer(staked_wal, tx_context::sender(ctx));
            };
            i = i + 1;
        };
        
        // 销毁空的向量
        vector::destroy_empty(staked_wal_vector);
        
        total_wal
    }
}
