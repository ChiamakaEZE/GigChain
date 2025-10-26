# GigChain ⛓️💼

A decentralized gig economy platform built on the Stacks blockchain, enabling secure, trustless connections between hirers and workers with Bitcoin-backed escrow payments.

## Overview

GigChain transforms the gig economy by eliminating centralized intermediaries through smart contract automation. Hirers post gigs with escrowed compensation, workers submit proposals with custom rates, and payments are automatically distributed upon completion—all secured by Bitcoin's immutability.

## Features

### For Hirers
- **Publish Gigs** - Create gig listings with detailed requirements and compensation
- **Secure Escrow** - Funds automatically locked in smart contract upon posting
- **Review Proposals** - Evaluate worker submissions and requested rates
- **Assign Gigs** - Select the most qualified worker for your needs
- **Release Payment** - Mark gigs complete and automatically distribute earnings
- **Cancel & Refund** - Cancel open gigs and receive immediate refund

### For Workers
- **Create Account** - Establish your on-chain professional identity
- **Discover Gigs** - Browse available opportunities across categories
- **Send Proposals** - Submit cover letters with custom rate requests
- **Earn in STX** - Receive payments directly in STX cryptocurrency
- **Build Reputation** - Track fulfilled gigs and total revenue on-chain

### Platform Features
- **Trustless Escrow** - Smart contract custody of funds until completion
- **Transparent Fees** - 2.5% platform service fee (adjustable by admin)
- **On-Chain Metrics** - Track gigs fulfilled, revenue, and quality ratings
- **Bitcoin Security** - Immutable transaction records on Bitcoin network
- **Censorship Resistant** - Fully decentralized with no single authority

## Smart Contract Functions

### Worker Management
- `create-worker-account` - Register worker profile with username and description
- `fetch-worker-account` - Query worker profile information

### Gig Lifecycle
- `publish-gig` - Create new gig with escrow
- `fetch-gig` - Retrieve gig details
- `cancel-gig` - Cancel gig and refund escrow (open gigs only)
- `complete-gig` - Mark gig complete and release payment

### Proposal System
- `send-proposal` - Submit proposal with cover letter and rate
- `fetch-proposal` - Retrieve proposal details
- `verify-proposal-submitted` - Check if worker has submitted proposal
- `assign-gig` - Select winning worker (hirers only)

### Platform Operations
- `fetch-service-fee-rate` - View current platform fee
- `modify-service-fee` - Update platform fee (admin only)

## Gig Workflow

1. **Hirer publishes gig** → STX locked in escrow
2. **Workers send proposals** → Cover letters with custom rate requests
3. **Hirer assigns gig** → Gig status changes to "Active"
4. **Work is delivered** → Hirer marks gig complete
5. **Payment distributed** → Worker receives earnings minus 2.5% fee
6. **Account updated** → Worker's metrics updated on-chain

## Gig Statuses

- `STATUS-OPEN (1)` - Accepting worker proposals
- `STATUS-ACTIVE (2)` - Worker assigned, work in progress
- `STATUS-COMPLETE (3)` - Gig finished, payment distributed
- `STATUS-CANCELLED (4)` - Gig cancelled by hirer

## Usage Examples

### Creating a Worker Account

```clarity
(contract-call? .gigchain create-worker-account "sarah-developer" u"Full-stack engineer specializing in Web3")
```

### Publishing a Gig

```clarity
;; Publish gig with 2000 STX compensation, deadline at block 120000
(contract-call? .gigchain publish-gig 
  "Smart Contract Audit" 
  u"Need security audit for DeFi protocol smart contracts"
  u2000000000 ;; 2000 STX in micro-STX
  u120000)
```

### Sending a Proposal

```clarity
(contract-call? .gigchain send-proposal 
  u1 
  u"Certified blockchain security auditor with 50+ audits completed" 
  u1800000000) ;; Requesting 1800 STX
```

### Completing a Gig

```clarity
;; Hirer releases payment to worker
(contract-call? .gigchain complete-gig u1)
```

## Security Considerations

- **Escrow Protection** - Funds locked in contract until gig completion
- **Authorization Guards** - Only hirers can complete/cancel their gigs
- **Duplicate Prevention** - Workers cannot submit multiple proposals per gig
- **Fee Limitations** - Platform fee capped at maximum 10%
- **Immutable Ledger** - All transactions permanently recorded on Bitcoin

## Roadmap

- [ ] Multi-phase payment milestones
- [ ] Decentralized dispute arbitration
- [ ] Worker rating and review system
- [ ] Skill-based worker categorization
- [ ] NFT-based achievement badges
- [ ] Native Bitcoin (L1) payment integration
- [ ] DAO governance for platform parameters

## Contributing

We welcome community contributions! To contribute:

1. Fork the repository
2. Create feature branch (`git checkout -b feature/game-changing-feature`)
3. Commit changes (`git commit -m 'Add game-changing feature'`)
4. Push to branch (`git push origin feature/game-changing-feature`)
5. Submit Pull Request
