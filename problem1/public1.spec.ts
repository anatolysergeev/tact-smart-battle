import '@ton/test-utils';
import {Blockchain, printTransactionFees} from '@ton/sandbox';
import { toNano } from '@ton/core';
import { Proposal } from '../output/solution1_Proposal';

it('100 submissions', async () => {
    const blockchain = await Blockchain.create();

    // create contract from init()
    const pp = await Proposal.fromInit({
        $$type: 'Init',
        proposalId: 0n,
        votingEndingAt: BigInt(Math.floor(Date.now() / 1000)) + 24n * 60n * 60n,
    })
    const proposal = blockchain.openContract(pp,);

    // deploy contract
    const deployer = await blockchain.treasury('deployer');
    await proposal.send(
        deployer.getSender(),
        {
            value: toNano('0.01'),
        },
        null, // empty message, handled by `receive()` without parameters
    );

    // vote
    for (let i = 0; i < 120; i++) {
        const voter = await blockchain.treasury('voter' + i);
        const res = await proposal.send(
            voter.getSender(),
            { value: toNano('0.1') },
            {
                $$type: 'Vote',
                value: true,
            },
        );
    }


    // the vote was counted
    const tt = await proposal.getProposalState()
    expect(tt).toMatchObject({ yesCount: 120n, noCount: 0n });
});



it('fail on same voter', async () => {
    const blockchain = await Blockchain.create();

    // create contract from init()
    const pp = await Proposal.fromInit({
        $$type: 'Init',
        proposalId: 0n,
        votingEndingAt: BigInt(Math.floor(Date.now() / 1000)) + 24n * 60n * 60n,
    })
    const proposal = blockchain.openContract(pp);

    // deploy contract
    const deployer = await blockchain.treasury('deployer');
    await proposal.send(
        deployer.getSender(),
        {
            value: toNano('0.01'),
        },
        null, // empty message, handled by `receive()` without parameters
    );

    // vote
    const voter = await blockchain.treasury('voter');
    const res1 = await proposal.send(
        voter.getSender(),
        { value: toNano('0.1') },
        {
            $$type: 'Vote',
            value: true,
        },
    );
    const res2 = await proposal.send(
        voter.getSender(),
        { value: toNano('0.1') },
        {
            $$type: 'Vote',
            value: true,
        },
    );

    // the vote was counted
    printTransactionFees(res1.transactions);
    printTransactionFees(res2.transactions);

    const tt = await proposal.getProposalState()
    expect(tt).toMatchObject({ yesCount: 1n, noCount: 0n });

    expect(res1.transactions).toHaveTransaction({
        to: proposal.address,
        exitCode: 0, // ← change it to yours
    });
    expect(res2.transactions).toHaveTransaction({
        to: proposal.address,
        success: false, // ← change it to yours
    });
});