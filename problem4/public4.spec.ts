import '@ton/test-utils';
import {Blockchain, printTransactionFees} from '@ton/sandbox';
import { toNano } from '@ton/core';
import { Proposal } from '../output/solution4_Proposal';
import { ProposalMaster } from '../output/solution4_ProposalMaster';

it('solution4', async () => {
    const blockchain = await Blockchain.create();

    // init master contract
    const proposalMaster = blockchain.openContract(
        await ProposalMaster.fromInit(),
    );

    // deploy master contract
    const masterDeployer = await blockchain.treasury('deployer');
    let resd =await proposalMaster.send(
        masterDeployer.getSender(),
        {
            value: toNano('0.1'),
        },
        null, // empty message, handled by `receive()` without parameters
    );
    printTransactionFees(resd.transactions);
    let resd1 =await proposalMaster.send(
      masterDeployer.getSender(),
      {
        value: toNano('0.1'),
      },
      null, // empty message, handled by `receive()` without parameters
    );
    printTransactionFees(resd1.transactions)
    let resd2 = await proposalMaster.send(
      masterDeployer.getSender(),
      {
        value: toNano('0.1'),
      },
      null, // empty message, handled by `receive()` without parameters
    );
    printTransactionFees(resd2.transactions)

    // create proposal
    const currentTime = BigInt(Math.floor(Date.now() / 1000));
    await proposalMaster.send(
        masterDeployer.getSender(),
        {
            value: toNano('0.1'),
            bounce: false,
        },
        {
            $$type: 'DeployNewProposal',
            votingEndingAt: currentTime + 24n * 60n * 60n,
        },
    );

    // vote
    const voter = await blockchain.treasury('voter');
    const proposal = blockchain.openContract(
        await Proposal.fromInit({
            $$type: 'ProposalInit',
            master: proposalMaster.address,
            proposalId: 0n,
        }),
    );
    await proposal.send(
        voter.getSender(),
        { value: toNano('0.1') },
        {
            $$type: 'Vote',
            value: true,
        },
    );

    // the vote was counted
    expect(await proposal.getProposalState()).toMatchObject({ yesCount: 1n, noCount: 0n });
});
