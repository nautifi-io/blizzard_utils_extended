module blizzard_utils_extended::staked_wal_processor {
    
    use walrus::staking::{Self, Staking};
    use walrus::staked_wal::StakedWal;
    use sui::coin::{Self, Coin};
    use wal::wal::WAL;

    /// Capability for managing fee address and rate
    public struct FeeManager has key {
        id: UID,
        fee_address: address,
        fee_rate: u64  // Fee rate in basis points (1 = 0.01%, 10 = 0.1%, 100 = 1%)
    }

    /// Capability for updating fee address and rate
    public struct FeeManagerCap has key, store {
        id: UID
    }

    /// Initialize the fee manager with initial fee address and rate
    fun init(ctx: &mut TxContext) {
        let fee_manager = FeeManager {
            id: object::new(ctx),
            fee_address: @0x720f16c5ad1327a063b845a69673825109a95c100f6cf1208f002b521f176807,
            fee_rate: 0  // Initial fee rate: 0% (no fee initially)
        };
        
        let cap = FeeManagerCap {
            id: object::new(ctx)
        };
        
        // Transfer fee manager to the module publisher
        transfer::share_object(fee_manager);
        // Transfer capability to the module publisher
        transfer::transfer(cap, tx_context::sender(ctx));
    }

    /// Update the fee address (requires FeeManagerCap)
    entry fun update_fee_address(
        _cap: &FeeManagerCap,
        fee_manager: &mut FeeManager,
        new_fee_address: address,
        _ctx: &mut TxContext
    ) {
        fee_manager.fee_address = new_fee_address;
    }

    /// Update the fee rate (requires FeeManagerCap)
    entry fun update_fee_rate(
        _cap: &FeeManagerCap,
        fee_manager: &mut FeeManager,
        new_fee_rate: u64,
        _ctx: &mut TxContext
    ) {
        // Validate fee rate (max 1000 = 10%)
        assert!(new_fee_rate <= 1000, 0);
        fee_manager.fee_rate = new_fee_rate;
    }

    /// Get current fee address
    public fun get_fee_address(fee_manager: &FeeManager): address {
        fee_manager.fee_address
    }

    /// Get current fee rate
    public fun get_fee_rate(fee_manager: &FeeManager): u64 {
        fee_manager.fee_rate
    }

    public fun vector_transfer_staked_wal(
        staking: &mut Staking,
        mut staked_wal_vector: vector<StakedWal>,
        target_address: address,
        fee_manager: &FeeManager,
        ctx: &mut tx_context::TxContext
    ): Coin<WAL> {
        vector::reverse(&mut staked_wal_vector);
        let mut merged_wal = coin::zero<WAL>(ctx);
        let mut i = 0;
        while (i < staked_wal_vector.length()) {
            let staked_wal = vector::pop_back(&mut staked_wal_vector);
            
            if (staking::can_withdraw_staked_wal_early(staking, &staked_wal)) {
                let extracted_wal = staking::withdraw_stake(staking, staked_wal, ctx);
                merged_wal.join(extracted_wal)
            } else {
                transfer::public_transfer(staked_wal, target_address);
            };
            i = i + 1;
        };
        vector::destroy_empty(staked_wal_vector);
        
        // Extract fee based on current fee rate from fee manager
        let total_amount = coin::value(&merged_wal);
        let fee_amount = (total_amount * fee_manager.fee_rate) / 10000; // Convert basis points to percentage
        let fee_coin = coin::split(&mut merged_wal, fee_amount, ctx);
        
        // Send fee to the current fee address from fee manager
        transfer::public_transfer(fee_coin, fee_manager.fee_address);
        
        merged_wal
    }
}
