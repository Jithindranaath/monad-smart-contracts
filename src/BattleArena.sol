// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {PetNFT} from "./PetNFT.sol";

contract BattleArena {
    PetNFT public petNfT;
    uint256 public nextQueueId;

    struct BattleQueue {
        uint256 petA;
        uint256 petB;
        address challenger;
        bool resolved;
    }

    mapping(uint256 => BattleQueue) public queues;

    event BattleQueued(uint256 indexed queueId, uint256 petA, uint256 petB);
    event BattleResolved(uint256 indexed queueId, uint256 winner, uint256 loser);

    constructor(PetNFT _petNfT) {
        petNfT = _petNfT;
    }

    function queueBattle(uint256 myPet, uint256 opponentPet) external returns (uint256 queueId) {
        require(petNfT.ownerOf(myPet) == msg.sender, "Not your pet");
        require(petNfT.ownerOf(opponentPet) != address(0), "Opponent pet does not exist");

        queueId = nextQueueId++;
        queues[queueId] = BattleQueue({
            petA: myPet,
            petB: opponentPet,
            challenger: msg.sender,
            resolved: false
        });

        emit BattleQueued(queueId, myPet, opponentPet);
        return queueId;
    }

    function resolveBattle(uint256 queueId) external {
        BattleQueue storage q = queues[queueId];
        require(!q.resolved, "Already resolved");

        PetNFT.Pet memory pA = petNfT.getPet(q.petA);
        PetNFT.Pet memory pB = petNfT.getPet(q.petB);

        // Monad-safe fast random (prevrandao is perfect here)
        uint256 rand = uint256(keccak256(abi.encodePacked(
            block.prevrandao,
            queueId,
            block.timestamp,
            msg.sender
        ))) % 100;

        uint256 dmgA = pA.attack + (rand % 22);
        uint256 dmgB = pB.attack + ((rand + 13) % 22);

        uint256 winner;
        uint256 loser;

        if (dmgA + pA.mood / 3 > dmgB + pB.defense) {
            winner = q.petA;
            loser = q.petB;
            petNfT.evolveAfterBattle(winner, pA.attack + 4, pA.defense + 2, pA.mood + 15);
        } else {
            winner = q.petB;
            loser = q.petA;
            petNfT.evolveAfterBattle(winner, pB.attack + 4, pB.defense + 2, pB.mood + 15);
        }

        q.resolved = true;
        emit BattleResolved(queueId, winner, loser);
        emit PetNFT.BattleWin(winner, loser);  // For OpenClaw listening
    }
}