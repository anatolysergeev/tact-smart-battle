import "@stdlib/deploy";

const ENCOUNTERED_IMPOSTER: Int = 2025;
const VOTING_CLOSED: Int = 2026;
const VOTING_MAX_PPL: Int = 2027;
const VOTING_ONE_VOICE: Int = 2028;
const DEADLINE_PASSED: Int = 2029;

struct ProposalInit {
    master: Address;
    proposalId: Int as uint6;
}

message DeployNewProposal {
    votingEndingAt: Int as uint32;
}

contract ProposalMaster {
    proposalId: Int as uint6 = 0;

    // deploy
    receive() {}

    receive(msg: DeployNewProposal) {
        throwUnless(DEADLINE_PASSED, now() <= msg.votingEndingAt);

        let proposalInit = ProposalInit{master: myAddress(), proposalId: self.proposalId};
        deploy(DeployParameters {
            init: initOf Proposal(proposalInit),
            mode: SendRemainingValue | SendIgnoreErrors,
            value: 0,
            body: msg.toCell()
        });

        self.proposalId += 1;
    }

    get fun nextProposalId(): Int {
        return self.proposalId + 1;
    }
}

// ==============================================================================

message Vote {
    value: Bool;
}

struct ProposalState {
    yesCount: Int as uint7;
    noCount: Int as uint7;
    master: Address;
    proposalId: Int as uint6;
    votingEndingAt: Int as uint32;
}

contract Proposal {
    votes: map<Int as uint32, Bool>;
    state: ProposalState;

    init(data: ProposalInit) {
        throwUnless(ENCOUNTERED_IMPOSTER, sender() == data.master);
        self.votes = emptyMap();
        self.state = ProposalState {
            yesCount: 0,
            noCount: 0,
            master: data.master,
            proposalId: data.proposalId,
            votingEndingAt: 0 // TODO
        };
    }

    receive(msg: DeployNewProposal) {
        throwUnless(ENCOUNTERED_IMPOSTER, sender() == self.state.master);
        self.state.votingEndingAt = msg.votingEndingAt;
    }

    receive(msg: Vote) {
        throwUnless(VOTING_CLOSED, now() <= self.state.votingEndingAt);
        throwUnless(VOTING_MAX_PPL, self.state.yesCount + self.state.noCount < 100);
        let sender = sender().asSlice().loadUint(32);
        throwUnless(VOTING_ONE_VOICE, !self.votes.exists(sender));

        if (msg.value) {
            self.state.yesCount += 1;
        } else {
            self.state.noCount += 1;
        }
        self.votes.set(sender, msg.value);
    }

    get fun proposalState(): ProposalState {
        return self.state
    }
}
