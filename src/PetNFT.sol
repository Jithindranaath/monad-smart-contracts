// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract PetNFT is ERC721, Ownable {
    struct Pet {
        uint256 hunger;      // 0-100
        uint256 mood;        // 0-100
        uint256 attack;
        uint256 defense;
        bytes32 personalityHash;  // Seed for OpenClaw AI
        string name;
    }

    mapping(uint256 => Pet) public pets;
    uint256 public nextTokenId;
    address public battleArena;   // Permission for evolveAfterBattle

    event Fed(uint256 indexed tokenId, uint256 newHunger);
    event Evolved(uint256 indexed tokenId, Pet pet);
    event BattleWin(uint256 indexed winner, uint256 indexed loser);

    constructor() ERC721("PetClaw", "CLAW") Ownable(msg.sender) {}

    function setBattleArena(address _battleArena) external onlyOwner {
        battleArena = _battleArena;
    }

    function mint(string calldata _name) external returns (uint256) {
        uint256 tokenId = nextTokenId++;
        _mint(msg.sender, tokenId);

        uint256 rand = uint256(keccak256(abi.encodePacked(block.timestamp, msg.sender, _name)));
        
        pets[tokenId] = Pet({
            hunger: 80,
            mood: 50,
            attack: 18 + (rand % 12),
            defense: 12 + ((rand >> 8) % 10),
            personalityHash: keccak256(abi.encodePacked(block.timestamp, msg.sender, _name)),
            name: _name
        });

        return tokenId;
    }

    function feed(uint256 tokenId) external {
        require(ownerOf(tokenId) == msg.sender, "Not owner");
        Pet storage pet = pets[tokenId];
        
        pet.hunger = pet.hunger > 18 ? pet.hunger - 18 : 0;
        pet.mood = pet.mood + 10 > 100 ? 100 : pet.mood + 10;

        emit Fed(tokenId, pet.hunger);
        emit Evolved(tokenId, pet);
    }

    function evolveAfterBattle(
        uint256 tokenId,
        uint256 newAttack,
        uint256 newDefense,
        uint256 newMood
    ) external {
        require(msg.sender == battleArena, "Only BattleArena");
        Pet storage pet = pets[tokenId];
        
        pet.attack = newAttack;
        pet.defense = newDefense;
        pet.mood = newMood > 100 ? 100 : newMood;

        emit Evolved(tokenId, pet);
    }

    function getPet(uint256 tokenId) external view returns (Pet memory) {
        require(_exists(tokenId), "Pet does not exist");
        return pets[tokenId];
    }

    function _exists(uint256 tokenId) internal view returns (bool) {
        return ownerOf(tokenId) != address(0);
    }
}