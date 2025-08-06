import "@stdlib/deploy";

const ENCOUNTERED_IMPOSTER: Int = 2025;
const VOTING_CLOSED: Int = 2025;
const VOTING_MAX_PPL: Int = 2026;
const VOTING_ONE_VOICE: Int = 2027;
const NOT_ENOUGH_TON: Int = 2028;

message Vote {
    value: Bool;
}

message IncrementVote {
    voter: Address;
    value: Bool;
}

struct ProposalState {
    yesCount: Int as uint7;
    noCount: Int as uint7;
}

struct Init {
    proposalId: Int as uint32;
    votingEndingAt: Int as uint32;
}

contract Proposal {
    data: Init;
    yesCount: Int as uint32;
    noCount: Int as uint32;

    init(data: Init) {
        self.data = data;
        self.yesCount = 0;
        self.noCount = 0;
    }

    // deploy
    receive() {}

    receive(msg: Vote) {
        let ctx: Context = context();
        throwUnless(VOTING_CLOSED, now() <= self.data.votingEndingAt);
        throwUnless(VOTING_MAX_PPL, self.yesCount + self.noCount < 100);
        throwUnless(NOT_ENOUGH_TON, ctx.value >= MIN_FORWARD_VOTER_FEE);

        deploy(DeployParameters {
            init: initOf ProposalVoter(sender(),  myAddress(), false),
            mode: SendRemainingValue | SendIgnoreErrors,
            value: 0,
            body: msg.toCell()
        });
    }

    receive(msg: IncrementVote) {
        if (msg.value) {
            self.yesCount += 1;
        } else {
            self.noCount += 1;
        }

        cashback(msg.voter)
    }

    get fun proposalState(): ProposalState {
        return ProposalState{yesCount: self.yesCount, noCount:self.noCount}
    }
}

contract ProposalVoter(
    owner: Address,
    proposal: Address,
    isVoted: Bool
) {

    receive(msg: Vote) {
        if (!self.isVoted && sender() == self.proposal) {
            self.isVoted = true;
            send(SendParameters {
                to: self.proposal,
                value: 0,
                mode: SendRemainingValue | SendIgnoreErrors,
                body: IncrementVote{voter: self.owner, value: msg.value}.toCell()
            });
        } else {
            cashback(self.owner)
        }
    }
}

const MIN_FORWARD_VOTER_FEE: Int = ton("0.1");