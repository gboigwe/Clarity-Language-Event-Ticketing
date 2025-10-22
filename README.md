# Event Ticketing Smart Contract

A decentralized event ticketing platform built with Clarity on Stacks blockchain. Each ticket enabling true ownership, resale capabilities, and fraud prevention.

## Features

### 🎫 Event Management
- Create events with custom details (name, venue, date, capacity)
- Multi-tier ticket pricing (VIP, Regular, Early Bird)
- Cancel events with automatic refund support
- Real-time ticket availability tracking

### 💰 Ticket Operations
- **Primary Sales**: Purchase tickets directly from organizers
- **Secondary Market**: List and buy tickets from other attendees
- **Transfers**: Gift tickets to friends and family
- **Refunds**: Two-step refund system (request → approve)

### 🔒 Security Features
- Ownership verification on all operations
- Prevents double-spending and ticket reuse
- Authorization checks (only organizers manage events)
- Event check-in system to prevent duplicate entry

## Contract Functions

### Public Functions (10)
1. `create-event` - Create a new event
2. `set-ticket-price` - Set prices for different ticket tiers
3. `purchase-ticket` - Buy a ticket (mints NFT)
4. `cancel-event` - Cancel an event
5. `list-ticket-for-resale` - List ticket on secondary market
6. `buy-resale-ticket` - Purchase from resale market
7. `use-ticket` - Mark ticket as used (check-in)
8. `request-refund` - Request refund for cancelled event
9. `approve-refund` - Organizer processes refund
10. `transfer-ticket` - Transfer ticket ownership

### Read-Only Functions (6)
- `get-event` - Fetch event details
- `get-ticket` - Fetch ticket details
- `get-ticket-price` - Get price for ticket tier
- `get-event-count` - Total events created
- `get-ticket-count` - Total tickets minted
- `is-ticket-owner` - Check ticket ownership

## Quick Start

### Prerequisites
```bash
npm install -g @hirosystems/clarinet-cli
```

### Installation
```bash
git clone https://github.com/gboigwe/Clarity-Language-Event-Ticketing.git
cd event-ticketing
clarinet integrate
```

### Testing
```bash
clarinet console
```

Example usage:
```clarity
;; Create an event
(contract-call? .event_ticket create-event 
    "Tech Conference 2025" 
    "Lagos Convention Center" 
    u144 
    u100)

;; Set VIP ticket price (5 STX, 20 available)
(contract-call? .event_ticket set-ticket-price 
    u0 
    "VIP" 
    u5000000 
    u20)

;; Purchase a ticket
(contract-call? .event_ticket purchase-ticket u0 "VIP")
```

## Architecture

### Data Structure
- **Events**: Maps event-id → event details
- **Ticket Prices**: Maps (event-id, ticket-type) → pricing info
- **Tickets**: Maps ticket-id → ticket NFT data
- **Refund Requests**: Maps ticket-id → refund status

### Error Codes
| Code | Error |
|------|-------|
| u100 | Owner only |
| u101 | Not found |
| u103 | Invalid price |
| u104 | Sold out |
| u106 | Not authorized |
| u107 | Ticket already used |
| u108 | Event inactive |
| u109 | Not listed for resale |
| u110 | Cannot buy own ticket |
| u111 | Event not cancelled |

## Use Cases

✅ Concerts and music festivals  
✅ Sports events and tournaments  
✅ Tech conferences and meetups  
✅ Theater and cinema shows  
✅ Virtual events with NFT tickets

## Why Blockchain Ticketing?

- **No Fraud**: Each ticket is a unique, verifiable NFT
- **Transparent Resale**: Fair secondary market with price visibility
- **Instant Refunds**: Automatic refunds for cancelled events
- **Lower Fees**: No middleman, direct organizer-to-attendee
- **Proof of Attendance**: Tickets become collectible memories

## Deployment

### Testnet
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/testnet.yaml
```

### Mainnet
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/mainnet.yaml
```

## Contributing

Contributions welcome! Please open an issue or submit a pull request.

## License

MIT

## Resources

- [Stacks Documentation](https://docs.stacks.co)
- [Clarity Language Reference](https://book.clarity-lang.org)
- [Video Tutorial Series](https://youtu.be/4J0ypx3ntAo)

## Author

Built by [Gbolahan Akande] - Stacks Developer
Twitter: [@AgeNeutral] - AgeDevs 

---

⭐ Star this repo if you found it helpful!  
🐛 Found a bug? [Open an issue](issues-link)  
💬 Questions? Join our [Discord community](discord-link)
