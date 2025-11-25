# Multisig Social 

A Bitcoin social wallet built on Stacks that combines multisig security with social recovery and group payment features. Split bills, manage shared funds, and recover your wallet with trusted friends—all secured by Bitcoin.

## Features

###  Multisig Wallets
- Create shared wallets with customizable signature thresholds
- Require multiple approvals for transactions
- Perfect for couples, roommates, or team treasuries

###  Social Recovery
- Add trusted guardians to your wallet
- Recover access if you lose your keys
- Requires majority guardian approval for security

###  Group Payment Splits
- Split bills and expenses among friends
- Track who owes what automatically
- Perfect for shared dinners, rent, or group trips

###  Bitcoin Security
- Secured by Bitcoin's proof-of-work
- Built on Stacks for smart contract functionality
- Non-custodial—you always control your funds

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) v16 or higher
- A Stacks wallet (Leather, Xverse, etc.)

### Installation

```bash
# Clone the repository
git clone https://github.com/onyeka427/Multisig-Social.git
cd multisig-social

# Install Clarinet (if not already installed)
curl -L https://github.com/hirosystems/clarinet/releases/download/v2.0.0/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin/

# Check the contract
clarinet check

# Run tests
clarinet test
```

## Smart Contract Usage

### Creating a Wallet

```clarity
;; Create a 2-of-3 multisig wallet
(contract-call? .multisig-social create-wallet 
    "Family Savings"
    (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
          'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
          'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
    u2)
```

### Proposing a Transaction

```clarity
;; Propose sending 1000 STX
(contract-call? .multisig-social propose-transaction
    u0  ;; wallet-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
    u1000000  ;; amount in microSTX
    u"Monthly rent payment")
```

### Signing a Transaction

```clarity
;; Sign transaction #0
(contract-call? .multisig-social sign-transaction u0)
```

### Executing a Transaction

```clarity
;; Execute once threshold is met
(contract-call? .multisig-social execute-transaction u0)
```

### Social Recovery

```clarity
;; Add a guardian
(contract-call? .multisig-social add-guardian
    u0  ;; wallet-id
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Initiate recovery (as guardian)
(contract-call? .multisig-social initiate-recovery
    u0  ;; wallet-id
    'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP)  ;; new owner

;; Other guardians approve
(contract-call? .multisig-social approve-recovery u0)

;; Execute recovery (after majority approval)
(contract-call? .multisig-social execute-recovery u0)
```

### Payment Splits

```clarity
;; Create a payment split for dinner
(contract-call? .multisig-social create-payment-split
    u0  ;; wallet-id
    u300000  ;; total amount (300 STX)
    (list 
        { addr: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, amount: u100000 }
        { addr: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, amount: u100000 }
        { addr: 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC, amount: u100000 })
    u"Dinner at Bitcoin Pizza")
```

## Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `create-wallet` | Create a new multisig wallet | name, signers list, threshold |
| `propose-transaction` | Propose a new transaction | wallet-id, recipient, amount, memo |
| `sign-transaction` | Sign a pending transaction | tx-id |
| `execute-transaction` | Execute an approved transaction | tx-id |
| `add-guardian` | Add a recovery guardian | wallet-id, guardian address |
| `initiate-recovery` | Start account recovery | wallet-id, new-owner |
| `approve-recovery` | Approve a recovery request | wallet-id |
| `execute-recovery` | Complete account recovery | wallet-id |
| `create-payment-split` | Create a bill split | wallet-id, amount, participants, memo |

### Read-Only Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `get-wallet` | Get wallet details | wallet-id |
| `get-transaction` | Get transaction details | tx-id |
| `is-wallet-member` | Check if address is a member | wallet-id, member |
| `is-guardian` | Check if address is a guardian | wallet-id, guardian |
| `get-recovery-request` | Get recovery request details | wallet-id |

## Deployment

### Testnet

```bash
# Deploy to testnet
clarinet deploy --testnet

# Or using Clarinet's deployment plans
clarinet deployments apply -p deployments/testnet.yaml
```

### Mainnet

```bash
# Deploy to mainnet (after thorough testing!)
clarinet deployments apply -p deployments/mainnet.yaml
```

## Security Considerations

 **Important Security Notes:**

1. **Audit Required**: This contract should be professionally audited before mainnet deployment
2. **Threshold Selection**: Choose appropriate thresholds (recommend 2-of-3 or 3-of-5 for most use cases)
3. **Guardian Trust**: Only add guardians you deeply trust—they can recover your wallet
4. **Test Thoroughly**: Test all functions on testnet with real-world scenarios
5. **Key Management**: Signers must securely manage their private keys

## Use Cases

- ** Family Budgets**: Shared household expenses requiring spousal approval
- ** Roommate Rent**: Split bills and manage shared apartment costs
- ** Small Business**: Team treasury with multi-party approval
- ** Group Events**: Manage funds for trips, parties, or events
- ** Couple Savings**: Joint savings with mutual consent for withdrawals
- ** Student Organizations**: Club treasuries with oversight

## Roadmap

- [ ] Add recurring payment support
- [ ] Implement spending limits per signer
- [ ] Add sBTC support for Bitcoin-native transactions
- [ ] Build mobile app with React Native
- [ ] Integrate with popular Stacks wallets
- [ ] Add notification system for pending transactions
- [ ] Implement time-locked transactions
- [ ] Add support for NFT transfers