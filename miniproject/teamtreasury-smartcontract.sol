/*
preamble of this Project: Quantum Nexus Collective Fund smartcontract

1.teamtreasury smartcontract is initiated
2.required variables are initiated seperately and in struct
3.members are mapped as true by boss
4. modifiers for onlyowner and onlyteam where made
5.constructer initialises the message sender as owner
6.function setmywallet gets the teammember names and the initial token from owner
7.function propose expenditure gets the required transaction amount from user
8.approve proposal and reject proposal calculates the status of the transaction and approve or reject it
9.Events are recorded at required places
10.required outputs are shown


*/




// SPDX-License-Identifier: MIT
pragma solidity 0.8.0;

contract teamtreasury {

address public boss;
uint public treasurybalance;
uint public totalmembers;
bool public alreadyset;

mapping(address=>bool) public members;

enum status { pending , approved , rejected }
enum vote { none , yes , no }

struct proposal {
    address proposer;
    uint amount;
    uint yescount;
    uint nocount;
    status currentstatus;
    mapping(address=>vote) votes;
}

proposal[] public allproposals;


event walletset(address[] members, uint tokens);
event proposalmade(uint id, address proposer, uint amount);
event voted(uint proposalid, address voter, string choice);
event proposalstatus(uint proposalid, string status);

modifier onlyowner(){
    require(msg.sender==boss,"not boss");
    _;
}

modifier onlyteam(){
    require(members[msg.sender],"not member");
    _;
}

constructor(){
 boss = msg.sender;
}

// set the members and treasury once
function setmywallet(address[] calldata list,uint starttokens) external onlyowner {

    require(!alreadyset,"done");

    require(starttokens>0,"zero tokens");
    require(list.length>0,"no members");

    for(uint i=0;i<list.length;i++){
        require(list[i]!=boss,"boss not allowed");
        members[list[i]]=true;
    }
    totalmembers=list.length;
    treasurybalance=starttokens;
    alreadyset=true;

    emit walletset(list, starttokens);
}

// ask for money
function proposeexpenditure(uint amt) external onlyteam {
    require(amt>0,"bad amt");

    allproposals.push();
    uint pid = allproposals.length-1;
    proposal storage p = allproposals[pid];
    p.proposer=msg.sender;
    p.amount=amt;
    p.currentstatus=status.pending;

    // auto yes for self
    p.votes[msg.sender]=vote.yes;
    p.yescount=1;

    emit proposalmade(pid, msg.sender, amt);
    emit voted(pid, msg.sender, "yes");
}

// say yes
function approveproposal(uint pid) external onlyteam {

    proposal storage p=allproposals[pid];

    require(p.currentstatus==status.pending,"not waiting");

    require(p.votes[msg.sender]==vote.none,"voted");

    p.votes[msg.sender]=vote.yes;
    p.yescount++;

    emit voted(pid, msg.sender, "yes");


    if(p.yescount*100>=70*totalmembers){
        if(p.amount <=treasurybalance){
            treasurybalance -=p.amount;
            p.currentstatus=status.approved;
            emit proposalstatus(pid, "approved");
        } else {
            p.currentstatus=status.rejected;
            emit proposalstatus(pid, "not enough funds");
        }
    }

    else if(p.nocount*100> 30*totalmembers){
        p.currentstatus=status.rejected;
        emit proposalstatus(pid, "rejected");
    }
}

// say no
function rejectproposal(uint pid) external onlyteam {
    proposal storage p=allproposals[pid];
    require(p.currentstatus==status.pending,"not waiting");
    require(p.votes[msg.sender]==vote.none,"voted");

    p.votes[msg.sender]=vote.no;
    p.nocount++;

    emit voted(pid, msg.sender, "no");

    // check status here
    if(p.yescount*100 >=70*totalmembers){
        if(p.amount <=treasurybalance){
            treasurybalance -=p.amount;
            p.currentstatus=status.approved;
            emit proposalstatus(pid, "approved");
        } else {
            p.currentstatus=status.rejected;
            emit proposalstatus(pid,"not enough funds");
        }
    }
    else if(p.nocount*100 >30*totalmembers){
        p.currentstatus=status.rejected;

        emit proposalstatus(pid, "rejected");
    }
}

// see proposal
function viewproposal(uint pid) external view returns(
    address who,
    uint amt,
    uint y,
    uint n,

    string memory stat
){
    proposal storage p=allproposals[pid];
    string memory s;

    if(p.currentstatus==status.pending)s="pending";
    
    else if(p.currentstatus==status.approved)s="approved";

    else s="rejected";

    return (p.proposer,p.amount,p.yescount,p.nocount,s);
}

}


/*
Input
boss:0x5B38Da6a701c568545dCfcB03FcB875f56beddC4
setmywallet: [0xAb8483F64d9C6d1EcF9b849Ae677dD3315835cb2,0x4B20993Bc481177ec7E8f571ceCaE8A9e22C02db,0x78731D3Ca6b7E34aC0F824c42a7cC18A495cabaB,0x617F2E2fD72FD9D5503197092aC168c91465E7f2],1000
using 0xAb8483F64d9C6d1EcF9b849Ae677dD3315835cb2 as transacting teammate's address

propose expenditure: 300

now checking initial outputs:
totalmembers: 4
treasurybalance: 1000

now lets votes

for first transaction, id=0
so if we give 3 votes for 0xAb8483F64d9C6d1EcF9b849Ae677dD3315835cb2 in acceptproposal:
transaction true,
treasury balance will be 700 after giving

if 2 votes rejections
then transaction cancelled

viewproposal can be used to check proposal status


*/