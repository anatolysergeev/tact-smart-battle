import "@stdlib/deploy";

const VOTING_CLOSED: Int = 2025;
const VOTING_MAX_PPL: Int = 2026;
const VOTING_ONE_VOICE: Int = 2027;

message(123) Vote {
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
    votingEndingAt: Int as uint32;
    yesCount: Int as uint7;
    noCount: Int as uint7;
    votes: map<Int as uint26, Bool>;

    init(data: Init) {
        self.votingEndingAt = data.votingEndingAt;
        self.yesCount = 0;
        self.noCount = 0;
        self.votes = emptyMap();
    }

    // deploy
    receive() { }

    receive(msg: Vote) {
        throwUnless(VOTING_CLOSED, now() <= self.votingEndingAt);
        let sender = sender().asSlice().loadUint(26);
        throwUnless(VOTING_ONE_VOICE, !self.votes.exists(sender));

        if (msg.value) {
            self.yesCount += 1;
        } else {
            self.noCount += 1;
        }
        self.votes.set(sender, msg.value);
    }

    get fun proposalState(): ProposalState {
        return ProposalState{yesCount: self.yesCount, noCount: self.noCount}
    }
}