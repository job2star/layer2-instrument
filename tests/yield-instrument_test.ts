import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.170.0/testing/asserts.ts';

Clarinet.test({
    name: "Agricultural Entity Registration Test",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const block = chain.mineBlock([
            Tx.contractCall(
                'yield-instrument', 
                'register-agricultural-entity', 
                [
                    types.ascii('farm'),
                    types.ascii('Organic Family Farm - California')
                ],
                deployer.address
            )
        ]);

        // Check transaction result
        block.receipts[0].result.expectOk();
    }
});

Clarinet.test({
    name: "Field Registration Test",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const block = chain.mineBlock([
            Tx.contractCall(
                'yield-instrument', 
                'register-field', 
                [
                    types.ascii('North Meadow'),
                    types.uint(50),
                    types.ascii('Loamy Sand')
                ],
                deployer.address
            )
        ]);

        // Check transaction result
        block.receipts[0].result.expectOk();
    }
});

Clarinet.test({
    name: "Cultivation Event Recording Test",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        // First register a field
        const registrationBlock = chain.mineBlock([
            Tx.contractCall(
                'yield-instrument', 
                'register-field', 
                [
                    types.ascii('Test Field'),
                    types.uint(25),
                    types.ascii('Clay')
                ],
                deployer.address
            )
        ]);

        // Record a cultivation event for the registered field
        const eventBlock = chain.mineBlock([
            Tx.contractCall(
                'yield-instrument', 
                'record-cultivation-event', 
                [
                    types.uint(1),  // Assuming the first field gets ID 1
                    types.ascii('Corn'),
                    types.ascii('Organic Fertilizer'),
                    types.ascii('Spring Planting 2023')
                ],
                deployer.address
            )
        ]);

        // Check transaction result
        eventBlock.receipts[0].result.expectOk();
    }
});